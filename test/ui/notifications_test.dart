import 'package:echurch_core/core/exceptions/app_exception.dart';
import 'package:echurch_core/core/result.dart';
import 'package:echurch_core/data/repositories/notification/notification_repository.dart';
import 'package:echurch_core/domain/models/auth/auth_session.dart';
import 'package:echurch_core/domain/models/notification/app_notification.dart';
import 'package:echurch_desktop/ui/dashboard/dashboard_viewmodel.dart';
import 'package:echurch_desktop/ui/notifications/notifications_screen.dart';
import 'package:echurch_desktop/ui/notifications/notifications_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:echurch_core/testing/user_admin_fakes.dart';

class _FakeNotifications implements NotificationRepository {
  var calls = 0;
  final dismissed = <String>[];
  AppException? dismissError;
  var items = [
    AppNotification(
      key: 'CHILD_NO_MINISTRY:2:5',
      kind: NotificationKind.childNoMinistry,
      title: 'Davi pode entrar no Soldadinhos de Cristo',
      message: 'Tem 3 anos e não está em nenhum ministério. Incluir no Soldadinhos de Cristo (3 a 10 anos)?',
      date: DateTime(2026, 11, 22),
      churchName: 'Sede - Rolândia',
      target: NotificationTarget.child,
      targetId: 2,
      dismissable: true,
    ),
    const AppNotification(key: 'DUPLICATES', kind: NotificationKind.duplicates, title: '2 cadastros duplicados para juntar', message: 'Em Membros > Cadastros duplicados.', target: NotificationTarget.duplicates),
  ];

  @override
  Future<Result<List<AppNotification>>> list() async {
    calls++;
    return Result.ok(items);
  }

  @override
  Future<Result<void>> dismiss(String key) async {
    if (dismissError case final error?) return Result.error(error);
    dismissed.add(key);
    return Result.done;
  }
}

const _secretaria = AuthSessionUser(login: 'maria', name: 'Maria', firstAccess: false, churchId: 1, roles: ['ROLE_SECRETARIA']);
const _consulta = AuthSessionUser(login: 'joao', name: 'João', firstAccess: false, churchId: 1, roles: ['ROLE_USER']);

void main() {
  late _FakeNotifications repository;
  late DashboardViewModel navigation;

  NotificationsViewModel viewModelFor(AuthSessionUser user) {
    repository = _FakeNotifications();
    navigation = DashboardViewModel();
    return NotificationsViewModel(repository: repository, session: sessionSignedInAs(user), navigation: navigation, refreshEvery: Duration.zero)..init();
  }

  test('busca ao entrar e ao voltar para a tela inicial', () async {
    final viewModel = viewModelFor(_secretaria);
    await pumpEventQueue();
    expect(repository.calls, 1);
    expect(viewModel.count, 2);

    navigation.selectNavItem(DashboardViewModel.membersNavItem);
    await pumpEventQueue();
    expect(repository.calls, 1);
    navigation.selectNavItem('inicio');
    await pumpEventQueue();
    expect(repository.calls, 2, reason: 'voltou para a tela inicial');
  });

  test('quem só consulta não busca', () async {
    final viewModel = viewModelFor(_consulta);
    await pumpEventQueue();
    expect(viewModel.enabled, isFalse);
    expect(repository.calls, 0);
  });

  testWidgets('tela: avisos com data e igreja; dispensar só nos que podem; duplicados leva a Membros', (tester) async {
    tester.view.physicalSize = const Size(1600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final viewModel = viewModelFor(_secretaria);
    await tester.runAsync(pumpEventQueue);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: navigation,
        child: MaterialApp(
          home: Scaffold(body: NotificationsScreen(viewModel: viewModel)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Davi pode entrar no Soldadinhos de Cristo'), findsOneWidget);
    expect(find.text('22/11/2026 · Sede - Rolândia'), findsOneWidget);
    expect(find.text('Dispensar'), findsOneWidget, reason: 'a de duplicados não se dispensa');

    await tester.tap(find.text('Dispensar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Dispensar'));
    await tester.runAsync(pumpEventQueue);
    await tester.pumpAndSettle();
    expect(repository.dismissed, ['CHILD_NO_MINISTRY:2:5']);
    expect(find.text('Davi pode entrar no Soldadinhos de Cristo'), findsNothing);

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(navigation.selectedNavItem, DashboardViewModel.membersNavItem);
    expect(navigation.isSecretariaExpanded, isTrue);
    expect(navigation.takeMembersStart().view, MembersView.duplicates, reason: 'abre direto os cadastros duplicados');
    expect(navigation.takeMembersStart().view, MembersView.list, reason: 'uma vez só');
  });

  test('cônjuges a revisar abrem direto a revisão', () {
    final navigation = DashboardViewModel()..openMembers(MembersView.spouseReview);
    expect(navigation.selectedNavItem, DashboardViewModel.membersNavItem);
    expect(navigation.takeMembersStart().view, MembersView.spouseReview);
  });

  for (final admin in [true, false]) {
    testWidgets('alvará: "Abrir" leva às Igrejas só para o Administrador (admin: $admin)', (tester) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final viewModel = viewModelFor(_secretaria);
      repository.items = [
        AppNotification(
          key: 'CHURCH_PERMIT:1:2019-01-11',
          kind: NotificationKind.churchPermitExpired,
          title: 'Alvará da Sede - Rolândia venceu em 11/01/2019',
          date: DateTime(2019, 1, 11),
          churchName: 'Sede - Rolândia',
          target: NotificationTarget.church,
          targetId: 1,
          dismissable: true,
        ),
      ];
      await tester.runAsync(pumpEventQueue);
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: navigation,
          child: MaterialApp(
            home: Scaffold(
              body: NotificationsScreen(viewModel: viewModel, canOpenChurches: admin),
            ),
          ),
        ),
      );
      await tester.runAsync(viewModel.load.execute);
      await tester.pumpAndSettle();

      expect(find.text('Alvará da Sede - Rolândia venceu em 11/01/2019'), findsOneWidget);
      expect(find.text('Dispensar'), findsOneWidget);
      if (!admin) {
        expect(find.text('Abrir'), findsNothing, reason: 'a secretaria não edita igrejas');
        return;
      }
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      expect(navigation.selectedNavItem, DashboardViewModel.churchesNavItem);
    });
  }

  testWidgets('sem notificações: aviso', (tester) async {
    final viewModel = viewModelFor(_secretaria);
    repository.items = [];
    await tester.runAsync(pumpEventQueue);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: navigation,
        child: MaterialApp(
          home: Scaffold(body: NotificationsScreen(viewModel: viewModel)),
        ),
      ),
    );
    await tester.runAsync(viewModel.load.execute);
    await tester.pumpAndSettle();
    expect(find.text('Nenhuma notificação.'), findsOneWidget);
  });

  test('tipos e destinos da API', () {
    expect(NotificationKind.fromApi('CHILD_ADULT'), NotificationKind.childAdult);
    expect(NotificationKind.fromApi('NOVO'), NotificationKind.other);
    expect(NotificationTarget.fromApi('SPOUSE_REVIEW'), NotificationTarget.spouseReview);
    expect(NotificationTarget.fromApi(null), NotificationTarget.none);
  });
}
