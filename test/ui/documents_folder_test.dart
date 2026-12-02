import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/system/system_rules_notifier.dart';
import 'package:echurch_desktop/data/repositories/system/system_repository.dart';
import 'package:echurch_desktop/data/services/local/document_folder.dart';
import 'package:echurch_desktop/domain/models/auth/auth_session.dart';
import 'package:echurch_desktop/domain/models/system/system_info.dart';
import 'package:echurch_desktop/ui/main/widgets/top_header.dart';
import 'package:echurch_desktop/ui/settings/general_screen.dart';
import 'package:echurch_desktop/ui/settings/general_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../support/user_admin_fakes.dart';

class _FakeSystem extends Fake implements SystemRepository {
  @override
  Future<Result<SystemRules>> rules() async => const Result.ok(SystemRules.defaults);
}

class _FakeFolder implements DocumentFolder {
  static const standardPath = r'C:\Users\x\OneDrive\Documentos\eChurch';
  String? custom;
  final opened = <String?>[];
  String? picked = r'D:\Igreja\PDFs';

  @override
  Future<String> current() async => custom ?? standardPath;

  @override
  Future<String> standard() async => standardPath;

  @override
  Future<bool> isCustom() async => custom != null;

  @override
  Future<Result<String>> choose(String? path) async {
    custom = path;
    return Result.ok(await current());
  }

  @override
  Future<Result<void>> open({String? subfolder}) async {
    opened.add(subfolder);
    return Result.done;
  }

  @override
  Future<String?> pick({String? initialDirectory}) async => picked;
}

const _consulta = AuthSessionUser(login: 'joao', name: 'João', firstAccess: false, churchId: 1, roles: ['ROLE_USER']);

void main() {
  late _FakeFolder folder;

  Future<GeneralViewModel> viewModelFor(AuthSessionUser user) async {
    folder = _FakeFolder();
    final repository = _FakeSystem();
    final session = sessionSignedInAs(user);
    final vm = GeneralViewModel(
      repository: repository,
      systemRules: SystemRulesNotifier(repository: repository, sessionNotifier: session),
      session: session,
      folder: folder,
    )..init();
    await pumpEventQueue();
    return vm;
  }

  test('a pasta em uso começa na padrão; escolher e voltar à padrão', () async {
    final vm = await viewModelFor(secretary);
    expect(vm.showFolder, isTrue);
    expect(vm.folderPath, _FakeFolder.standardPath);
    expect(vm.isCustomFolder, isFalse);

    await vm.chooseFolder.execute(r'D:\Igreja\PDFs');
    expect(vm.folderPath, r'D:\Igreja\PDFs');
    expect(vm.isCustomFolder, isTrue);

    await vm.chooseFolder.execute(null);
    expect(vm.folderPath, _FakeFolder.standardPath);
    expect(vm.isCustomFolder, isFalse);
  });

  test('quem não gera documentos não vê o cartão da pasta', () async {
    expect((await viewModelFor(_consulta)).showFolder, isFalse);
  });

  testWidgets('Configurações > Geral: escolher pasta, abrir e voltar à padrão', (tester) async {
    tester.view.physicalSize = const Size(1400, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    late GeneralViewModel vm;
    await tester.runAsync(() async => vm = await viewModelFor(admin));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: GeneralScreen(viewModel: vm)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('PASTA DOS DOCUMENTOS'), findsOneWidget);
    expect(find.text(_FakeFolder.standardPath), findsOneWidget);
    expect(find.text('Padrão'), findsOneWidget);
    expect(find.byKey(const ValueKey('documents-folder-reset')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('documents-folder-choose')));
    await tester.pumpAndSettle();
    expect(find.text(r'D:\Igreja\PDFs'), findsOneWidget);
    expect(find.text('Escolhida'), findsOneWidget);
    expect(find.textContaining('passam a ser gravados em'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('documents-folder-open')));
    await tester.pumpAndSettle();
    expect(folder.opened, [null]);

    await tester.tap(find.byKey(const ValueKey('documents-folder-reset')));
    await tester.pumpAndSettle();
    expect(find.text(_FakeFolder.standardPath), findsOneWidget);
  });

  testWidgets('barra superior: o botão da pasta só para quem gera documentos', (tester) async {
    for (final (user, visible) in [(secretary, true), (_consulta, false)]) {
      final folder = _FakeFolder();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AuthSessionNotifier>.value(value: sessionSignedInAs(user)),
            Provider<DocumentFolder>.value(value: folder),
          ],
          child: const MaterialApp(home: Scaffold(body: DocumentsFolderButtonWidget())),
        ),
      );
      await tester.pump();
      expect(find.byKey(const ValueKey('documents-folder-button')), visible ? findsOneWidget : findsNothing);
      if (visible) {
        await tester.tap(find.byKey(const ValueKey('documents-folder-button')));
        await tester.pump();
        expect(folder.opened, [null]);
      }
    }
  });
}
