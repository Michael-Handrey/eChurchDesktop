import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/church/church_context_notifier.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/child/child_repository.dart';
import 'package:echurch_desktop/data/repositories/member/member_repository.dart';
import 'package:echurch_desktop/data/repositories/notification/notification_repository.dart';
import 'package:echurch_desktop/domain/models/notification/app_notification.dart';
import 'package:echurch_desktop/ui/dashboard/dashboard_viewmodel.dart';
import 'package:echurch_desktop/ui/notifications/notifications_viewmodel.dart';
import 'package:echurch_desktop/domain/models/auth/auth_session.dart';
import 'package:echurch_desktop/ui/main/widgets/top_header.dart';
import 'package:echurch_desktop/ui/main/widgets/user_menu.dart';
import 'package:echurch_desktop/ui/members/member_quick_search_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../support/user_admin_fakes.dart';

/// A busca rápida só consulta ao digitar; aqui ninguém digita.
class _UnusedChildren implements ChildRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _UnusedMemberRepository implements MemberRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _FakeNotifications implements NotificationRepository {
  var items = const [
    AppNotification(key: 'CHILD_ADULT:1', kind: NotificationKind.childAdult, title: 'Lucas fez 18 anos', dismissable: true),
    AppNotification(key: 'DUPLICATES', kind: NotificationKind.duplicates, title: '2 cadastros duplicados para juntar'),
  ];

  @override
  Future<Result<List<AppNotification>>> list() async => Result.ok(items);

  @override
  Future<Result<void>> dismiss(String key) async => Result.done;
}

const _admin = AuthSessionUser(login: 'michael', name: 'Michael Handrey dos Santos Augusto', firstAccess: false, churchId: 1, roles: [AuthSessionUser.adminRole]);

void main() {
  late DashboardViewModel navigation;
  final notifications = _FakeNotifications();

  Future<void> pumpHeader(WidgetTester tester, double width, {AuthSessionUser user = _admin}) async {
    tester.view.physicalSize = Size(width, 400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final session = sessionSignedInAs(user);
    final churchContext = ChurchContextNotifier(churchRepository: FakeChurchRepository(), sessionNotifier: session);
    navigation = DashboardViewModel();
    await tester.runAsync(pumpEventQueue);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthSessionNotifier>.value(value: session),
          ChangeNotifierProvider.value(value: churchContext),
          ChangeNotifierProvider(
            create: (_) => MemberQuickSearchViewModel(repository: _UnusedMemberRepository(), children: _UnusedChildren(), session: session),
          ),
          ChangeNotifierProvider.value(value: navigation),
          ChangeNotifierProvider(
            create: (_) => NotificationsViewModel(repository: notifications, session: session, navigation: navigation, refreshEvery: Duration.zero)..init(),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: Column(children: [TopHeaderWidget()])),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('larga: nome e perfil do usuário ao lado do avatar', (tester) async {
    await pumpHeader(tester, 1600);
    expect(find.text('Michael Handrey dos Santos Augusto'), findsOneWidget);
    expect(find.text('Administrador'), findsOneWidget);
    expect(tester.getTopRight(find.byType(UserMenuWidget)).dx, closeTo(1600 - 28, 1), reason: 'usuário encostado à direita');
  });

  testWidgets('estreita (janela 960 menos o menu lateral): só o avatar, sem estourar', (tester) async {
    await pumpHeader(tester, 660);
    expect(find.text('Michael Handrey dos Santos Augusto'), findsNothing);
    expect(find.text('MA'), findsOneWidget, reason: 'iniciais no avatar');
    expect(find.byKey(const ValueKey('busca-rapida')), findsOneWidget);
    expect(tester.getTopRight(find.byType(UserMenuWidget)).dx, closeTo(660 - 28, 1), reason: 'usuário encostado à direita');
  });

  testWidgets('líder de ministério sozinho: sem a busca rápida de membros, usuário à direita', (tester) async {
    await pumpHeader(
      tester,
      1600,
      user: const AuthSessionUser(login: 'ana', name: 'Ana Souza', firstAccess: false, churchId: 1, roles: [AuthSessionUser.ministryLeaderRole]),
    );
    expect(find.byKey(const ValueKey('busca-rapida')), findsNothing);
    expect(find.text('Líder de ministério'), findsOneWidget, reason: 'perfil sob o nome');
    expect(tester.getTopRight(find.byType(UserMenuWidget)).dx, closeTo(1600 - 28, 1));
  });

  testWidgets('sino: o número de notificações e, ao clicar, a tela de notificações', (tester) async {
    await pumpHeader(tester, 1600);
    await tester.runAsync(pumpEventQueue);
    await tester.pumpAndSettle();
    expect(find.descendant(of: find.byKey(const ValueKey('notifications-bell')), matching: find.text('2')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('notifications-bell')));
    expect(navigation.selectedNavItem, DashboardViewModel.notificationsNavItem);
  });

  testWidgets('quem não é Secretaria nem Administrador não tem o sino', (tester) async {
    await pumpHeader(
      tester,
      1600,
      user: const AuthSessionUser(login: 'joao', name: 'João', firstAccess: false, churchId: 1, roles: [AuthSessionUser.userRole]),
    );
    expect(find.byKey(const ValueKey('notifications-bell')), findsNothing);
  });
}
