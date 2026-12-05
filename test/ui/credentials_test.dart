import 'dart:typed_data';

import 'package:echurch_core/core/church/church_context_notifier.dart';
import 'package:echurch_core/core/exceptions/app_exception.dart';
import 'package:echurch_core/core/result.dart';
import 'package:echurch_core/data/repositories/credential/credential_repository.dart';
import 'package:echurch_desktop/data/services/local/document_files.dart';
import 'package:echurch_core/domain/models/member/credential.dart';
import 'package:echurch_desktop/ui/members/credentials/credentials_screen.dart';
import 'package:echurch_desktop/ui/members/credentials/credentials_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:echurch_core/testing/user_admin_fakes.dart';

const _ana = CredentialRow(id: 1, name: 'Ana Souza', churchName: 'Sede - Rolândia', roleName: 'DIACONISA');
const _bruno = CredentialRow(id: 2, name: 'Bruno Lima', churchName: 'Sede - Rolândia', printed: true);
const _carla = CredentialRow(id: 3, name: 'Carla Dias', churchName: 'Sede - Rolândia', problems: ['Sem CPF', 'Sem RG']);
const _davi = CredentialRow(id: 4, name: 'Davi Neto', churchName: 'Sede - Rolândia', problems: ['Menor de 12 anos']);

class _FakeCredentials implements CredentialRepository {
  final lists = <({int? churchId, bool onlyPending})>[];
  final printed = <List<int>>[];
  AppException? printError;

  @override
  Future<Result<List<CredentialRow>>> list({int? churchId, bool onlyPending = false}) async {
    lists.add((churchId: churchId, onlyPending: onlyPending));
    return Result.ok(onlyPending ? const [_ana, _carla, _davi] : const [_ana, _bruno, _carla, _davi]);
  }

  @override
  Future<Result<Uint8List>> print(List<int> memberIds) async {
    printed.add(memberIds);
    if (printError case final error?) return Result.error(error);
    return Result.ok(Uint8List.fromList([37, 80, 68, 70]));
  }
}

class _FakeDocuments implements DocumentFiles {
  final saved = <({String folder, String name, int size})>[];

  @override
  Future<Result<String>> saveAndOpen({required String folder, required String name, required Uint8List bytes}) async {
    saved.add((folder: folder, name: name, size: bytes.length));
    return Result.ok('C:\\Users\\x\\Documents\\eChurch\\$folder\\$name');
  }
}

void main() {
  late _FakeCredentials repository;
  late _FakeDocuments documents;

  Future<CredentialsViewModel> viewModel() async {
    repository = _FakeCredentials();
    documents = _FakeDocuments();
    final churchContext = ChurchContextNotifier(churchRepository: FakeChurchRepository(), sessionNotifier: sessionSignedInAs(secretary));
    await pumpEventQueue();
    final viewModel = CredentialsViewModel(repository: repository, documents: documents, churchContext: churchContext, now: () => DateTime(2026, 11, 29, 15, 30, 5));
    await viewModel.load.execute();
    return viewModel;
  }

  group('ViewModel', () {
    test('começa nas pendentes da igreja em uso; "Todas" para reimprimir', () async {
      final vm = await viewModel();
      expect(repository.lists.single.onlyPending, isTrue);
      expect(repository.lists.single.churchId, isNotNull);
      expect(vm.rows.map((row) => row.name), ['Ana Souza', 'Carla Dias', 'Davi Neto']);
      expect(vm.blockedCount, 2);

      vm.setTab(CredentialTab.all);
      await pumpEventQueue();
      expect(repository.lists.last.onlyPending, isFalse);
      expect(vm.rows, hasLength(4));
    });

    test('filtro por igreja: começa na igreja em uso; "Todas as igrejas" busca sem igreja', () async {
      final vm = await viewModel();
      final first = repository.lists.single.churchId;
      expect(vm.churchId, first);
      expect(vm.canFilterChurch, isTrue, reason: 'a secretaria do teste alcança mais de uma');
      vm.toggle(_ana, true);

      vm.setChurch(null);
      await pumpEventQueue();
      expect(repository.lists.last.churchId, isNull);
      expect(vm.selected, isEmpty, reason: 'trocar a igreja limpa a seleção');

      vm.setChurch(2);
      await pumpEventQueue();
      expect(repository.lists.last.churchId, 2);
    });

    test('quem não pode ser impresso não é marcado; "marcar todas" pega só as que podem', () async {
      final vm = await viewModel();
      vm.toggle(_carla, true);
      expect(vm.selected, isEmpty);

      vm.toggleAll(true);
      expect(vm.selected, {1});
      expect(vm.allSelected, isTrue);
      vm.toggleAll(false);
      expect(vm.selected, isEmpty);
    });

    test('imprimir envia os marcados, grava o PDF em Credenciais e recarrega', () async {
      final vm = await viewModel();
      vm.setTab(CredentialTab.all);
      await pumpEventQueue();
      vm.toggle(_bruno, true);
      vm.toggle(_ana, true);

      await vm.print.execute();

      expect(repository.printed.single, [1, 2], reason: 'na ordem da lista');
      expect(documents.saved.single, (folder: 'Credenciais', name: 'credenciais-20261129-153005.pdf', size: 4));
      expect((vm.print.result! as Ok<String>).value, endsWith('credenciais-20261129-153005.pdf'));
      expect(vm.selected, isEmpty);
      await pumpEventQueue();
      expect(repository.lists, hasLength(3), reason: 'recarregou');
    });

    test('erro da API (quem não pode ser impresso) chega à tela e nada é gravado', () async {
      final vm = await viewModel();
      repository.printError = const ValidationException('Não dá para imprimir a carteirinha de: Carla Dias (sem cpf).');
      vm.toggle(_ana, true);
      await vm.print.execute();

      expect(vm.print.result, isA<Error<String>>());
      expect(documents.saved, isEmpty);
      expect(vm.selected, {1}, reason: 'continua marcado para tentar de novo');
    });
  });

  group('Tela', () {
    Future<CredentialsViewModel> pump(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late CredentialsViewModel vm;
      await tester.runAsync(() async => vm = await viewModel());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CredentialsScreen(viewModel: vm),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return vm;
    }

    testWidgets('tabela no padrão das listas: colunas, aviso, motivo na Situação e sem caixa para quem não pode', (tester) async {
      await pump(tester);
      for (final title in ['Nome', 'Cargo', 'Igreja', 'Situação']) {
        expect(find.text(title), findsWidgets, reason: 'coluna $title');
      }
      expect(find.textContaining('2 membros não podem ter a credencial impressa'), findsOneWidget);
      expect(find.text('Sem CPF, Sem RG'), findsOneWidget);
      expect(find.text('Menor de 12 anos'), findsOneWidget);
      expect(find.text('Pendente'), findsOneWidget, reason: 'Ana');
      expect(find.byType(Checkbox), findsNWidgets(2), reason: 'a do título e a da Ana (Carla e Davi não podem)');
      expect(find.textContaining('Imprimir'), findsNothing, reason: 'nada marcado');
      expect(find.text('3 membros  ·  1 pode ser impressa'), findsOneWidget);
    });

    testWidgets('marcar e imprimir mostra onde o PDF foi gravado', (tester) async {
      await pump(tester);
      await tester.tap(find.byType(Checkbox).last); // Ana
      await tester.pump();
      expect(find.text('Imprimir 1 credencial'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Imprimir 1 credencial'));
      await tester.pumpAndSettle();

      expect(repository.printed.single, [1]);
      expect(find.textContaining('Credenciais geradas e marcadas como impressas'), findsOneWidget);
    });
  });
}
