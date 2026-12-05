import 'package:echurch_core/core/church/church_context_notifier.dart';
import 'package:echurch_core/domain/models/auth/auth_session.dart';
import 'package:echurch_core/testing/user_admin_fakes.dart';
import 'package:echurch_desktop/ui/main/widgets/top_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

const _adminOfBranch = AuthSessionUser(login: 'admin', name: 'Admin', firstAccess: false, churchId: 2, roles: [AuthSessionUser.adminRole]);

void main() {
  testWidgets('seletor da barra superior: administrador escolhe a igreja no menu', (tester) async {
    // Fora do relógio simulado do testWidgets: a carga das igrejas é assíncrona de verdade.
    final notifier = (await tester.runAsync(() async {
      final notifier = ChurchContextNotifier(churchRepository: FakeChurchRepository(), sessionNotifier: sessionSignedInAs(_adminOfBranch));
      await pumpEventQueue();
      return notifier;
    }))!;
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: notifier,
        child: const MaterialApp(
          home: Scaffold(body: Center(child: ChurchSelectorWidget())),
        ),
      ),
    );

    expect(find.text('Filial - Londrina'), findsOneWidget);
    await tester.tap(find.byType(ChurchSelectorWidget));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckedPopupMenuItem<int>).first); // Sede - Rolândia
    await tester.pumpAndSettle();

    expect(notifier.selected?.id, 1);
    expect(find.text('Sede - Rolândia'), findsOneWidget);
  });
}
