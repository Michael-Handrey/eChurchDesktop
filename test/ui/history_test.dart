import 'package:echurch_core/core/exceptions/app_exception.dart';
import 'package:echurch_core/core/result.dart';
import 'package:echurch_core/domain/models/history/church_history.dart';
import 'package:echurch_core/testing/church_history_fakes.dart';
import 'package:echurch_core/ui/history/church_history_view.dart';
import 'package:echurch_desktop/ui/history/history_screen.dart';
import 'package:echurch_desktop/ui/history/history_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final _today = DateTime(2026, 12, 5);

void main() {
  late FakeChurchHistoryRepository repository;

  Future<HistoryViewModel> viewModelWith(ChurchHistoryDraft? stored) async {
    repository = FakeChurchHistoryRepository(stored: stored, today: _today);
    final viewModel = HistoryViewModel(repository: repository, today: () => _today)..init();
    await pumpEventQueue();
    return viewModel;
  }

  group('ViewModel', () {
    test('carrega o cadastro e a prévia troca os marcadores', () async {
      final viewModel = await viewModelWith(sampleHistoryDraft);

      expect(viewModel.loaded, isTrue);
      expect(viewModel.hasChanges, isFalse);
      expect(viewModel.lastChange, isNull, reason: 'o exemplo não tem data de alteração');
      expect(viewModel.preview!.paragraphs.last, contains('18 anos'));
      expect(viewModel.preview!.pillars.first.tag, 'Desde 2008');
      expect(viewModel.paragraphKeys, hasLength(2));
    });

    test('sem cadastro: rascunho vazio, sem prévia; salvar mostra o que falta e não grava', () async {
      final viewModel = await viewModelWith(null);

      expect(viewModel.draft.exists, isFalse);
      expect(viewModel.preview, isNull);
      viewModel.addParagraph();
      viewModel.addPillar();
      await viewModel.save.execute();

      expect(viewModel.errorOf('foundedOn'), 'Informe a data de fundação');
      expect(viewModel.errorOf('title'), 'Informe o título');
      expect(viewModel.errorOf('paragraphs[0]'), 'Escreva o parágrafo ou remova');
      expect(viewModel.errorOf('pillars[0].text'), 'Informe o texto');
      expect(repository.saved, isEmpty);
    });

    test('data futura não vale', () async {
      final viewModel = await viewModelWith(sampleHistoryDraft);
      viewModel.update((draft) => draft.withFoundedOn(DateTime(2027)), field: 'foundedOn');
      await viewModel.save.execute();
      expect(viewModel.errorOf('foundedOn'), 'A data não pode ser futura');
    });

    test('mover leva a chave junto; remover e adicionar respeitam o limite', () async {
      final viewModel = await viewModelWith(sampleHistoryDraft);
      final [first, second] = viewModel.paragraphKeys;

      viewModel.moveParagraph(0, 1);
      expect(viewModel.paragraphKeys, [second, first]);
      expect(viewModel.draft.paragraphs.first, startsWith('Hoje'));
      viewModel.moveParagraph(1, 1);
      expect(viewModel.paragraphKeys, [second, first], reason: 'o último não desce');

      viewModel.removePillar(0);
      expect(viewModel.draft.pillars.single.icon, HistoryPillarIcon.heart);
      for (var i = 0; i < 10; i++) {
        viewModel.addPillar();
      }
      expect(viewModel.draft.pillars, hasLength(ChurchHistoryDraft.maxPillars));
      expect(viewModel.canAddPillar, isFalse);
      expect(viewModel.hasChanges, isTrue);
    });

    test('salvar grava, mostra quem alterou e recria os campos', () async {
      final viewModel = await viewModelWith(sampleHistoryDraft);
      final revision = viewModel.revision;
      viewModel.setPillar(1, (pillar) => pillar.copyWith(icon: HistoryPillarIcon.dove), field: 'icon');
      viewModel.setParagraph(0, 'Novo começo.');

      await viewModel.save.execute();

      expect(repository.saved.single.pillars[1].icon, HistoryPillarIcon.dove);
      expect(repository.saved.single.paragraphs.first, 'Novo começo.');
      expect(viewModel.hasChanges, isFalse);
      expect(viewModel.revision, greaterThan(revision));
      expect(viewModel.lastChange, startsWith('Alterada por Maria Silva em '));
    });

    test('erro da API fica no campo e some quando o campo muda; mexer na lista apaga os erros por posição', () async {
      final viewModel = await viewModelWith(sampleHistoryDraft);
      repository.saveError = const ValidationException('Revise os campos destacados.', fields: {'title': 'Até 120 caracteres.', 'pillars[1].text': 'Até 600 caracteres.'});
      viewModel.update((draft) => draft.copyWith(title: 'Outro'), field: 'title');

      await viewModel.save.execute();
      expect(viewModel.save.result, isA<Error<ChurchHistoryDraft>>());
      expect(viewModel.errorOf('title'), 'Até 120 caracteres.');
      expect(viewModel.errorOf('pillars[1].text'), 'Até 600 caracteres.');

      viewModel.update((draft) => draft.copyWith(title: 'Mais outro'), field: 'title');
      expect(viewModel.errorOf('title'), isNull);
      viewModel.movePillar(1, -1);
      expect(viewModel.errorOf('pillars[1].text'), isNull);
    });

    test('desfazer volta ao gravado', () async {
      final viewModel = await viewModelWith(sampleHistoryDraft);
      viewModel.removeParagraph(0);
      viewModel.update((draft) => draft.copyWith(motto: ''), field: 'motto');
      viewModel.discard();
      expect(viewModel.draft, sampleHistoryDraft);
      expect(viewModel.hasChanges, isFalse);
    });

    test('falha ao carregar: fica sem cadastro e permite tentar de novo', () async {
      repository = FakeChurchHistoryRepository(stored: sampleHistoryDraft)..loadError = const NetworkException();
      final viewModel = HistoryViewModel(repository: repository, today: () => _today)..init();
      await pumpEventQueue();
      expect(viewModel.loaded, isFalse);

      repository.loadError = null;
      await viewModel.load.execute();
      expect(viewModel.loaded, isTrue);
    });
  });

  group('Tela', () {
    Future<HistoryViewModel> pumpScreen(WidgetTester tester, ChurchHistoryDraft? stored) async {
      tester.view.physicalSize = const Size(1600, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late HistoryViewModel viewModel;
      await tester.runAsync(() async => viewModel = await viewModelWith(stored));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: HistoryScreen(viewModel: viewModel)),
        ),
      );
      await tester.pumpAndSettle();
      return viewModel;
    }

    testWidgets('mostra o formulário e a prévia; Salvar só com alteração', (tester) async {
      await pumpScreen(tester, sampleHistoryDraft);

      expect(find.text('História da Igreja'), findsOneWidget);
      expect(find.byType(ChurchHistoryView), findsOneWidget);
      expect(find.text('DESDE 2008'), findsOneWidget, reason: 'prévia com {ano} trocado');
      expect(find.widgetWithText(TextFormField, 'Desde {ano}'), findsOneWidget, reason: 'o campo guarda o marcador');
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Salvar')).onPressed, isNull);

      await tester.enterText(find.widgetWithText(TextFormField, 'Uma Trajetória Guiada pela Fé'), 'Nossa História');
      await tester.pumpAndSettle();
      expect(find.text('Nossa História'), findsNWidgets(2), reason: 'campo e prévia');

      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();
      expect(repository.saved.single.title, 'Nossa História');
      expect(find.text('História salva. O site e o app já mostram o texto novo.'), findsOneWidget);
    });

    testWidgets('sem cadastro: aviso, prévia pede a data e "Adicionar cartão" abre os campos', (tester) async {
      await pumpScreen(tester, null);

      expect(find.textContaining('Ainda não cadastrada'), findsOneWidget);
      expect(find.text('Informe a data de fundação para ver a prévia.'), findsOneWidget);

      await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Adicionar cartão'));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Adicionar cartão'));
      await tester.pumpAndSettle();
      expect(find.text('Cartão 1'), findsOneWidget);
      expect(find.widgetWithText(TextFormField, 'Etiqueta *'), findsOneWidget);
    });
  });
}
