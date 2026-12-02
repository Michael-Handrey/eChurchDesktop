import 'dart:typed_data';

import 'package:echurch_desktop/core/church/church_context_notifier.dart';
import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/member/member_repository.dart';
import 'package:echurch_desktop/data/repositories/ministry/ministry_repository.dart';
import 'package:echurch_desktop/data/repositories/report/report_repository.dart';
import 'package:echurch_desktop/data/services/local/document_files.dart';
import 'package:echurch_desktop/domain/models/member/member.dart';
import 'package:echurch_desktop/domain/models/ministry/ministry.dart';
import 'package:echurch_desktop/ui/core/share/app_date_picker.dart';
import 'package:echurch_desktop/ui/reports/report_catalog.dart';
import 'package:echurch_desktop/ui/reports/reports_screen.dart';
import 'package:echurch_desktop/ui/reports/reports_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/user_admin_fakes.dart';

class _FakeMinistries extends Fake implements MinistryRepository {
  final searches = <int?>[];

  @override
  Future<Result<List<Ministry>>> list({int? churchId, bool includeInactive = false}) async {
    searches.add(churchId);
    return const Result.ok([
      Ministry(id: 2, type: 'Ministério de Louvor', name: 'Adoração', churchId: 1, churchName: 'Sede - Rolândia'),
      Ministry(id: 5, type: 'Ministério Infantil', name: 'Soldadinhos de Cristo', churchId: 1, minAge: 3, maxAge: 10),
      Ministry(id: 6, type: 'Ministério X', name: 'Parado', churchId: 1, active: false),
    ]);
  }
}

class _FakeMembers extends Fake implements MemberRepository {
  @override
  Future<Result<List<EcclesiasticalRoleOption>>> roles() async => const Result.ok([
    EcclesiasticalRoleOption(id: 1, name: 'PASTOR'),
    EcclesiasticalRoleOption(id: 7, name: 'DIÁCONO'),
  ]);
}

class _FakeReports extends Fake implements ReportRepository {
  final memberCalls = <({int? churchId, int? roleId, bool withoutRole, bool includeInactive, bool onlyInactive, bool byRole})>[];

  @override
  Future<Result<Uint8List>> members({int? churchId, int? roleId, bool withoutRole = false, bool includeInactive = false, bool onlyInactive = false, bool byRole = false}) async {
    memberCalls.add((churchId: churchId, roleId: roleId, withoutRole: withoutRole, includeInactive: includeInactive, onlyInactive: onlyInactive, byRole: byRole));
    if (error case final error?) return Result.error(error);
    return Result.ok(Uint8List.fromList([37, 80, 68, 70]));
  }

  final calls = <({int? churchId, int? ministryId})>[];
  AppException? error;

  final childCalls = <({int? churchId, int minAge, int maxAge, DateTime? referenceDate})>[];
  final birthdayCalls = <({int? churchId, int month, int year})>[];
  final summaryCalls = <int?>[];

  @override
  Future<Result<Uint8List>> churchSummary({int? churchId}) async {
    summaryCalls.add(churchId);
    return Result.ok(Uint8List.fromList([37, 80, 68, 70]));
  }

  @override
  Future<Result<Uint8List>> birthdays({int? churchId, required int month, required int year}) async {
    birthdayCalls.add((churchId: churchId, month: month, year: year));
    if (error case final error?) return Result.error(error);
    return Result.ok(Uint8List.fromList([37, 80, 68, 70]));
  }

  @override
  Future<Result<Uint8List>> ministries({int? churchId, int? ministryId}) async {
    calls.add((churchId: churchId, ministryId: ministryId));
    if (error case final error?) return Result.error(error);
    return Result.ok(Uint8List.fromList([37, 80, 68, 70]));
  }

  @override
  Future<Result<Uint8List>> children({int? churchId, required int minAge, required int maxAge, DateTime? referenceDate}) async {
    childCalls.add((churchId: churchId, minAge: minAge, maxAge: maxAge, referenceDate: referenceDate));
    if (error case final error?) return Result.error(error);
    return Result.ok(Uint8List.fromList([37, 80, 68, 70]));
  }
}

class _FakeDocuments implements DocumentFiles {
  final saved = <({String folder, String name})>[];

  @override
  Future<Result<String>> saveAndOpen({required String folder, required String name, required Uint8List bytes}) async {
    saved.add((folder: folder, name: name));
    return Result.ok('C:/Users/x/Documents/eChurch/$folder/$name');
  }
}

void main() {
  late _FakeMinistries ministries;
  late _FakeReports reports;
  late _FakeDocuments documents;

  Future<ReportsViewModel> viewModel() async {
    ministries = _FakeMinistries();
    reports = _FakeReports();
    documents = _FakeDocuments();
    final churchContext = ChurchContextNotifier(churchRepository: FakeChurchRepository(), sessionNotifier: sessionSignedInAs(secretary));
    await pumpEventQueue();
    final vm = ReportsViewModel(reports: reports, ministryRepository: ministries, memberRepository: _FakeMembers(), documents: documents, churchContext: churchContext, now: () => DateTime(2026, 11, 30, 9, 15, 7));
    await vm.loadMinistries.execute();
    return vm;
  }

  group('ViewModel', () {
    test('começa no primeiro relatório, na igreja em uso e com os ministérios ativos', () async {
      final vm = await viewModel();
      expect(vm.selected.id, ReportCatalog.ministries);
      expect(vm.churchId, isNotNull);
      expect(ministries.searches.single, vm.churchId);
      expect(vm.ministries.map((ministry) => ministry.id), [2, 5], reason: 'o desativado fica fora');
    });

    test('busca na lista sem acento e sem maiúsculas; sem resultado, nenhum grupo', () async {
      final vm = await viewModel();
      vm.setSearch('ADOLESCENTES');
      expect(vm.groups.keys, ['Crianças e Adolescentes']);
      vm.setSearch('presença');
      expect(vm.groups, isEmpty);
    });

    test('trocar a igreja recarrega os ministérios e limpa o escolhido', () async {
      final vm = await viewModel();
      vm.setMinistry(2);
      vm.setChurch(null);
      await pumpEventQueue();
      expect(ministries.searches.last, isNull);
      expect(vm.ministryId, isNull);
      expect(vm.showMinistryChurch, isTrue);
    });

    test('gerar envia os filtros e grava o PDF em Relatórios', () async {
      final vm = await viewModel();
      vm.setMinistry(2);

      await vm.generate.execute();

      expect(reports.calls.single, (churchId: vm.churchId, ministryId: 2));
      expect(documents.saved.single, (folder: 'Relatórios', name: 'ministerios-20261130-091507.pdf'));
      expect((vm.generate.result! as Ok<String>).value, endsWith('.pdf'));
    });

    test('crianças: igreja, faixa 0–17 e a data da idade (sem ministério)', () async {
      final vm = await viewModel();
      vm.select(ReportCatalog.children);
      expect((vm.minAge, vm.maxAge), (0, 17), reason: 'sem regras carregadas: idade adulta 18');
      expect(vm.referenceDate, DateTime(2026, 11, 30));
      expect(vm.referenceIsToday, isTrue);

      vm.setReferenceDate(DateTime(2027, 10, 12, 18));
      vm.setMinAge(3);
      vm.setMaxAge(10);
      await vm.generate.execute();

      expect(reports.childCalls.single, (churchId: vm.churchId, minAge: 3, maxAge: 10, referenceDate: DateTime(2027, 10, 12)));
      expect(documents.saved.single.name, 'criancas-20261130-091507.pdf');
    });

    test('aniversariantes: os 12 meses a partir do atual; gera com mês e ano', () async {
      final vm = await viewModel();
      vm.select(ReportCatalog.birthdays);
      expect(vm.birthdayMonth, DateTime(2026, 11));
      expect(vm.birthdayMonths.first, DateTime(2026, 11));
      expect(vm.birthdayMonths[2], DateTime(2027, 1), reason: 'janeiro já é do ano seguinte');
      expect(vm.birthdayMonths, hasLength(12));

      vm.setBirthdayMonth(DateTime(2027, 1, 20));
      await vm.generate.execute();

      expect(reports.birthdayCalls.single, (churchId: vm.churchId, month: 1, year: 2027));
      expect(documents.saved.single.name, 'aniversariantes-20261130-091507.pdf');
    });

    test('membros por cargo: cargos carregados; todos, um cargo ou "Sem cargo"; inativos', () async {
      final vm = await viewModel();
      await vm.loadRoles.execute();
      vm.select(ReportCatalog.members);
      expect(vm.roles.map((role) => role.name), ['PASTOR', 'DIÁCONO']);

      await vm.generate.execute();
      expect(reports.memberCalls.single, (churchId: vm.churchId, roleId: null, withoutRole: false, includeInactive: false, onlyInactive: false, byRole: false));
      expect(documents.saved.single.name, 'membros-cargo-20261130-091507.pdf');

      vm.setRole(ReportsViewModel.withoutRole);
      vm.setSituation(MemberSituation.all);
      vm.setByRole(true);
      await vm.generate.execute();
      expect(reports.memberCalls.last, (churchId: vm.churchId, roleId: null, withoutRole: true, includeInactive: true, onlyInactive: false, byRole: true));

      vm.setRole(7);
      await vm.generate.execute();
      expect(reports.memberCalls.last, (churchId: vm.churchId, roleId: 7, withoutRole: false, includeInactive: true, onlyInactive: false, byRole: true));

      vm.setSituation(MemberSituation.inactive);
      await vm.generate.execute();
      expect(reports.memberCalls.last, (churchId: vm.churchId, roleId: 7, withoutRole: false, includeInactive: false, onlyInactive: true, byRole: true));
    });

    test('resumo da igreja: só a igreja; grava em Relatórios', () async {
      final vm = await viewModel();
      vm.select(ReportCatalog.churchSummary);
      vm.setChurch(null);
      await pumpEventQueue();
      await vm.generate.execute();
      expect(reports.summaryCalls.single, isNull, reason: 'todas as igrejas');
      expect(documents.saved.single.name, 'resumo-igreja-20261130-091507.pdf');
    });

    test('faixa de idade: a inicial nunca passa da final (e vice-versa)', () async {
      final vm = await viewModel();
      vm.setMaxAge(5);
      vm.setMinAge(12);
      expect((vm.minAge, vm.maxAge), (12, 12));
      vm.setMaxAge(4);
      expect((vm.minAge, vm.maxAge), (4, 4));
    });

    test('erro da API (ninguém para listar) não grava nada', () async {
      final vm = await viewModel();
      reports.error = const ValidationException('Nenhum membro encontrado nos ministérios escolhidos.');
      await vm.generate.execute();
      expect(vm.generate.result, isA<Error<String>>());
      expect(documents.saved, isEmpty);
    });
  });

  group('Tela', () {
    testWidgets('lista à esquerda, relatório aberto à direita com os filtros; gerar avisa onde gravou', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late ReportsViewModel vm;
      await tester.runAsync(() async => vm = await viewModel());
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(body: ReportsScreen(viewModel: vm)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('MINISTÉRIOS'), findsOneWidget, reason: 'grupo da lista');
      expect(find.widgetWithText(ListTile, 'Ministérios'), findsOneWidget);
      expect(find.text('Igreja'), findsOneWidget, reason: 'a secretaria do teste alcança mais de uma');
      expect(find.text('Todos os ministérios'), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('reports-search')), 'presença');
      await tester.pump();
      expect(find.text('Nenhum relatório encontrado.'), findsOneWidget);
      await tester.enterText(find.byKey(const ValueKey('reports-search')), '');
      await tester.pump();

      await tester.tap(find.widgetWithText(ListTile, 'Crianças e Adolescentes'));
      await tester.pumpAndSettle();
      expect(find.text('Ministério'), findsNothing, reason: 'sem filtro de ministério');
      expect(find.text('Separar por ministério'), findsNothing);
      expect(find.text('Hoje'), findsNothing, reason: 'sem os atalhos de data');
      expect(find.text('30/11/2026 (hoje)'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('reports-reference-date')));
      await tester.pumpAndSettle();
      await tester.tap(find.descendant(of: find.byType(CalendarDatePicker), matching: find.text('12')));
      await tester.pump();
      await tester.tap(find.text('Confirmar'));
      await tester.pumpAndSettle();
      expect(find.text('12/11/2026'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Gerar PDF'));
      await tester.pumpAndSettle();
      expect(reports.childCalls.single.referenceDate, DateTime(2026, 11, 12));
      ScaffoldMessenger.of(tester.element(find.byType(ReportsScreen))).clearSnackBars();
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(ListTile, 'Aniversariantes'));
      await tester.pumpAndSettle();
      expect(find.text('Mês'), findsOneWidget);
      expect(find.text('Novembro de 2026'), findsOneWidget);

      await tester.tap(find.widgetWithText(ListTile, 'Membros'));
      await tester.pumpAndSettle();
      expect(find.text('Todos os cargos'), findsOneWidget);
      expect(find.text('Situação'), findsOneWidget);
      expect(find.text('Inativos'), findsOneWidget);
      expect(find.text('Alfabética'), findsOneWidget);
      expect(find.text('Por cargo'), findsOneWidget);

      await tester.tap(find.widgetWithText(ListTile, 'Ministérios'));
      await tester.pumpAndSettle();
      expect(find.text('Gerar PDF'), findsOneWidget, reason: 'o relatório aberto continua à direita');

      await tester.tap(find.widgetWithText(FilledButton, 'Gerar PDF'));
      await tester.pumpAndSettle();
      expect(reports.calls, hasLength(1));
      expect(find.textContaining('Relatório gerado'), findsOneWidget);
    });
  });

  testWidgets('calendário do app: em português, título inteiro, data por extenso; Confirmar devolve a data', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    DateTime? picked;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await showAppDatePicker(context: context, initialDate: DateTime(2026, 11, 30), firstDate: DateTime(2000), lastDate: DateTime(2100), helpText: 'Idade calculada em'),
            child: const Text('abrir'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Idade calculada em'), findsOneWidget);
    expect(find.text('segunda-feira, 30 de novembro de 2026'), findsOneWidget);
    expect(find.text('novembro de 2026'), findsOneWidget);
    expect(tester.getSize(find.byType(CalendarDatePicker)).width, AppDatePickerDialog.width - 24, reason: 'janela de 420, margem de 12 de cada lado');

    await tester.tap(find.text('12'));
    await tester.pump();
    expect(find.text('quinta-feira, 12 de novembro de 2026'), findsOneWidget);
    await tester.tap(find.text('Confirmar'));
    await tester.pumpAndSettle();
    expect(picked, DateTime(2026, 11, 12));
  });
}
