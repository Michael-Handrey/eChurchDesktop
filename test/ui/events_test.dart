import 'package:echurch_core/core/church/church_context_notifier.dart';
import 'package:echurch_core/core/exceptions/app_exception.dart';
import 'package:echurch_core/core/result.dart';
import 'package:echurch_core/data/repositories/event/event_repository.dart';
import 'package:echurch_core/domain/models/auth/auth_session.dart';
import 'package:echurch_core/domain/models/event/church_event.dart';
import 'package:echurch_desktop/ui/events/events_screen.dart';
import 'package:echurch_desktop/ui/events/events_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:echurch_core/testing/user_admin_fakes.dart';

final _family = ChurchEventItem(
  id: 1,
  churchId: 1,
  churchName: 'Sede - Rolândia',
  name: 'Culto da Família',
  type: EventType.service,
  startDate: DateTime(2026, 12, 6),
  startTime: '19:00',
  recurrence: EventRecurrence.weekly,
  schedule: 'Toda semana: domingo, 19h00',
  nextDate: DateTime(2026, 12, 6),
);

class _FakeEvents implements EventRepository {
  final agendas = <({int? churchId, DateTime from, DateTime to})>[];
  final saved = <(int?, EventDraft)>[];
  final toggled = <int>[];
  var conflictResult = const EventConflicts();
  AppException? saveError;

  @override
  Future<Result<List<EventOccurrence>>> agenda({int? churchId, required DateTime from, required DateTime to}) async {
    agendas.add((churchId: churchId, from: from, to: to));
    return Result.ok([
      EventOccurrence(eventId: 2, date: DateTime(2026, 12, 6), startTime: '19:00', name: 'Santa Ceia', description: 'Ceia do Senhor', type: EventType.specialService, priority: 1, highlighted: true, together: const ['Culto da Família']),
      EventOccurrence(eventId: 1, date: DateTime(2026, 12, 6), startTime: '19:00', name: 'Culto da Família', type: EventType.service, together: const ['Santa Ceia']),
      EventOccurrence(eventId: 3, date: DateTime(2026, 11, 30), startTime: '15:00', name: 'Tarde da Bênção', type: EventType.service),
    ]);
  }

  @override
  Future<Result<List<ChurchEventItem>>> list({int? churchId, bool includeInactive = false}) async => Result.ok([_family]);

  @override
  Future<Result<EventConflicts>> conflicts(EventDraft draft, {int? ignoreId}) async => Result.ok(conflictResult);

  @override
  Future<Result<ChurchEventItem>> save(int? id, EventDraft draft) async {
    if (saveError case final error?) return Result.error(error);
    saved.add((id, draft));
    return Result.ok(_family);
  }

  @override
  Future<Result<ChurchEventItem>> setActive(int id, bool active) async {
    toggled.add(id);
    return Result.ok(_family);
  }
}

const _consulta = AuthSessionUser(login: 'joao', name: 'João', firstAccess: false, churchId: 1, roles: ['ROLE_USER']);

void main() {
  late _FakeEvents repository;

  Future<EventsViewModel> viewModelFor(AuthSessionUser user) async {
    repository = _FakeEvents();
    final session = sessionSignedInAs(user);
    final churchContext = ChurchContextNotifier(churchRepository: FakeChurchRepository(), sessionNotifier: session);
    await pumpEventQueue();
    final vm = EventsViewModel(repository: repository, churchContext: churchContext, session: session, now: () => DateTime(2026, 12, 1, 10));
    vm.init();
    await pumpEventQueue();
    return vm;
  }

  group('ViewModel', () {
    test('a semana começa na segunda; navega e volta para esta semana', () async {
      final vm = await viewModelFor(secretary);
      expect(vm.weekStart, DateTime(2026, 11, 30));
      expect(vm.weekDays.last, DateTime(2026, 12, 6));
      expect(repository.agendas.single.from, DateTime(2026, 11, 30));
      expect(repository.agendas.single.to, DateTime(2026, 12, 6));
      expect(vm.occurrencesOn(DateTime(2026, 12, 6)).map((occurrence) => occurrence.name), ['Santa Ceia', 'Culto da Família']);

      vm.nextWeek();
      await pumpEventQueue();
      expect(repository.agendas.last.from, DateTime(2026, 12, 7));
      expect(vm.isThisWeek, isFalse);
      vm.thisWeek();
      await pumpEventQueue();
      expect(vm.weekStart, DateTime(2026, 11, 30));
    });

    test('só Secretaria/Administrador cadastram; salvar recarrega a agenda e a lista', () async {
      expect((await viewModelFor(_consulta)).canManage, isFalse);
      final vm = await viewModelFor(secretary);
      expect(vm.canManage, isTrue);
      final before = repository.agendas.length;
      await vm.save.execute((id: null, draft: const EventDraft(churchId: 1, name: 'Retiro', startTime: '08:00')));
      expect(repository.saved.single.$2.name, 'Retiro');
      expect(repository.agendas.length, before + 1);
    });

    test('nomes da semana do mês: 3º domingo, 1ª segunda, última sexta', () {
      expect(EventCalendar.position(3, DateTime.sunday), '3º');
      expect(EventCalendar.position(1, DateTime.monday), '1ª');
      expect(EventCalendar.position(5, DateTime.friday), 'última');
      expect(EventCalendar.position(5, DateTime.saturday), 'último');
      expect(EventCalendar.weekOfMonth(DateTime(2026, 12, 20)), 3);
    });
  });

  group('Tela', () {
    Future<EventsViewModel> pump(WidgetTester tester, AuthSessionUser user) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late EventsViewModel vm;
      await tester.runAsync(() async => vm = await viewModelFor(user));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: EventsScreen(viewModel: vm)),
        ),
      );
      await tester.pumpAndSettle();
      return vm;
    }

    testWidgets('agenda: 7 dias, o destaque com estrela; consulta não vê "Novo evento"', (tester) async {
      await pump(tester, _consulta);
      for (final day in ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM']) {
        expect(find.text(day), findsOneWidget);
      }
      expect(find.text('30/11 a 06/12/2026'), findsOneWidget);
      expect(find.text('Santa Ceia'), findsOneWidget);
      expect(find.byIcon(Icons.star), findsOneWidget, reason: 'só o destaque');
      expect(find.text('Também: Culto da Família'), findsOneWidget);
      expect(find.text('Ceia do Senhor'), findsOneWidget, reason: 'a descrição aparece no cartão');
      expect(find.text('Junto com: Santa Ceia'), findsOneWidget);
      expect(find.text('Novo evento'), findsNothing);
    });

    testWidgets('novo evento: confere encontros, avisa e salva', (tester) async {
      await pump(tester, secretary);
      repository.conflictResult = EventConflicts(
        total: 1,
        items: [EventConflict(date: DateTime(2026, 12, 6), startTime: '19:00', eventId: 1, name: 'Culto da Família')],
      );

      await tester.tap(find.text('Novo evento'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Nome *'), 'Culto de Natal');
      await tester.enterText(find.byKey(const ValueKey('event-start')), '1900');
      await tester.tap(find.text('Máxima'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('event-recurrence-EventRecurrence.none')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mensalmente').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('event-month-week-1-2')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3ª').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Depois de'));
      await tester.pump();
      await tester.enterText(find.byKey(const ValueKey('event-instagram')), 'https://www.instagram.com/p/natal');
      await tester.tap(find.widgetWithText(FilledButton, 'Cadastrar'));
      // O botão fica girando enquanto o aviso está aberto: avança o tempo em vez de esperar parar.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Coincide com outro evento'), findsOneWidget);
      expect(find.textContaining('“Culto de Natal” fica em destaque'), findsOneWidget);
      await tester.tap(find.text('Salvar assim mesmo'));
      await tester.pumpAndSettle();

      final draft = repository.saved.single.$2;
      expect((draft.name, draft.startTime, draft.priority), ('Culto de Natal', '19:00', 2));
      expect((draft.recurrence, draft.monthMode, draft.monthWeek, draft.monthWeekday), (EventRecurrence.monthly, EventMonthMode.weekday, 3, DateTime.tuesday), reason: 'começa pela data (terça 01/12) e escolhe a 3ª semana');
      expect(draft.occurrenceCount, 10);
      expect(draft.instagramUrl, 'https://www.instagram.com/p/natal');
      expect(find.text('Evento cadastrado.'), findsOneWidget);
    });

    testWidgets('eventos cadastrados: quando, próxima data; encerrar pede confirmação', (tester) async {
      final vm = await pump(tester, secretary);
      vm.setTab(EventsTab.registered);
      await tester.pumpAndSettle();
      expect(find.text('Toda semana: domingo, 19h00'), findsOneWidget);
      expect(find.textContaining('Próxima: 06/12/2026'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Encerrar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Encerrar'));
      await tester.pumpAndSettle();
      expect(repository.toggled, [1]);
    });
  });
}
