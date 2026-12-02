import 'dart:typed_data';

import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/member/member_repository.dart';
import 'package:echurch_desktop/data/repositories/report/report_repository.dart';
import 'package:echurch_desktop/data/services/local/document_files.dart';
import 'package:echurch_desktop/domain/models/member/member.dart';
import 'package:echurch_desktop/domain/models/report/member_document.dart';
import 'package:echurch_desktop/ui/documents/documents_screen.dart';
import 'package:echurch_desktop/ui/documents/documents_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _ana = MemberRow(id: 1, name: 'Ana Souza', status: MemberStatus.active, ecclesiasticalRoleName: 'DIACONISA', churchName: 'Sede - Rolândia');

class _FakeMembers extends Fake implements MemberRepository {
  final searches = <({MemberStatus? status, String? text})>[];

  @override
  Future<Result<MemberPage>> search({int? churchId, MemberStatus? status, String? text, int? ecclesiasticalRoleId, bool minors = false, int page = 0, int size = 20}) async {
    searches.add((status: status, text: text));
    return const Result.ok(MemberPage(items: [_ana], total: 1, page: 0, size: 8));
  }
}

class _FakeReports extends Fake implements ReportRepository {
  final calls = <({int personId, MemberDocumentType type, String? destinationChurch, String? destinationCity})>[];
  AppException? error;

  @override
  Future<Result<Uint8List>> memberDocument(int personId, MemberDocumentType type, {String? destinationChurch, String? destinationCity}) async {
    calls.add((personId: personId, type: type, destinationChurch: destinationChurch, destinationCity: destinationCity));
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
  late _FakeMembers members;
  late _FakeReports reports;
  late _FakeDocuments documents;

  DocumentsViewModel viewModel() {
    members = _FakeMembers();
    reports = _FakeReports();
    documents = _FakeDocuments();
    return DocumentsViewModel(reports: reports, members: members, documents: documents, now: () => DateTime(2026, 12, 1, 10, 5, 9), searchDelay: Duration.zero);
  }

  group('ViewModel', () {
    test('busca só membros ativos, a partir de 2 letras', () async {
      final vm = viewModel();
      vm.setSearch('a');
      await pumpEventQueue();
      expect(members.searches, isEmpty);

      vm.setSearch('an');
      await pumpEventQueue();
      expect(members.searches.single, (status: MemberStatus.active, text: 'an'));
      expect(vm.results, [_ana]);
    });

    test('declaração: só precisa do membro; grava em Documentos', () async {
      final vm = viewModel();
      expect(vm.canGenerate, isFalse);
      vm.selectMember(_ana);
      expect(vm.canGenerate, isTrue);

      await vm.generate.execute();

      expect(reports.calls.single, (personId: 1, type: MemberDocumentType.declaration, destinationChurch: null, destinationCity: null));
      expect(documents.saved.single, (folder: 'Documentos', name: 'declaracao-de-membro-1-20261201-100509.pdf'));
    });

    test('cartas pedem a igreja de destino', () async {
      final vm = viewModel();
      vm.selectType(MemberDocumentType.transfer);
      vm.selectMember(_ana);
      expect(vm.canGenerate, isFalse, reason: 'sem destino');

      vm.setDestinationChurch('Igreja Batista Central');
      vm.setDestinationCity('Londrina - PR');
      expect(vm.canGenerate, isTrue);
      await vm.generate.execute();

      expect(reports.calls.single, (personId: 1, type: MemberDocumentType.transfer, destinationChurch: 'Igreja Batista Central', destinationCity: 'Londrina - PR'));
    });

    test('erro da API chega à tela e nada é gravado', () async {
      final vm = viewModel();
      reports.error = const ValidationException('Só membros ativos recebem declaração de membro.');
      vm.selectMember(_ana);
      await vm.generate.execute();
      expect(vm.generate.result, isA<Error<String>>());
      expect(documents.saved, isEmpty);
    });
  });

  testWidgets('tela: lista dos documentos, busca do membro, destino nas cartas e gerar', (tester) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final vm = viewModel();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DocumentsScreen(viewModel: vm)),
      ),
    );

    for (final title in ['Declaração de membro', 'Carta de recomendação', 'Carta de transferência']) {
      expect(find.widgetWithText(ListTile, title), findsOneWidget);
    }
    expect(find.byKey(const ValueKey('documents-destination-church')), findsNothing, reason: 'declaração não tem destino');

    await tester.enterText(find.byKey(const ValueKey('documents-member-search')), 'Ana');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ListTile, 'Ana Souza'));
    await tester.pump();
    expect(find.text('Trocar'), findsOneWidget);

    await tester.tap(find.widgetWithText(ListTile, 'Carta de recomendação'));
    await tester.pump();
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Gerar PDF')).onPressed, isNull, reason: 'falta o destino');
    await tester.enterText(find.byKey(const ValueKey('documents-destination-church')), 'Igreja Batista Central');
    await tester.pump();

    await tester.tap(find.widgetWithText(FilledButton, 'Gerar PDF'));
    await tester.pumpAndSettle();
    expect(reports.calls.single.type, MemberDocumentType.recommendation);
    expect(find.textContaining('Documento gerado'), findsOneWidget);
  });
}
