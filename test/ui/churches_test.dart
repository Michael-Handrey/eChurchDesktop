import 'package:echurch_desktop/core/church/church_context_notifier.dart';
import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/church/church_admin_repository.dart';
import 'package:echurch_desktop/data/repositories/member/lookup_repository.dart';
import 'package:echurch_desktop/data/repositories/member/member_repository.dart';
import 'package:echurch_desktop/domain/models/church/church_details.dart';
import 'package:echurch_desktop/domain/models/member/member_form.dart';
import 'package:echurch_desktop/ui/churches/churches_screen.dart';
import 'package:echurch_desktop/ui/churches/churches_viewmodel.dart';
import 'package:echurch_desktop/ui/churches/form/church_form_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../support/user_admin_fakes.dart';

const _centro = NamedOption(id: 70, name: 'Centro');
const _maringa = CityOption(id: 7, name: 'Maringá', state: 'PR');

/// Rascunho completo e válido (CNPJ com os dígitos certos).
final _validDraft = ChurchDraft(
  tradeName: 'Igreja Missionária Deus é Fiel',
  legalName: 'Igreja Missionária Deus é Fiel',
  cnpj: '11.222.333/0001-81',
  openingDate: DateTime(2024, 1, 10),
  permitStartDate: DateTime(2024, 2, 1),
  permitEndDate: DateTime(2025, 2, 1),
  postalCode: '87060-420',
  streetType: StreetType.street,
  streetName: 'Universo',
  streetNumber: '1173',
  city: _maringa,
  district: _centro,
);

ChurchDetails _church(int id, String name, {bool headquarters = false, bool active = true, int users = 0, int members = 10}) => ChurchDetails(
  id: id,
  name: name,
  headquarters: headquarters,
  active: active,
  memberCount: members,
  activeUserCount: users,
  draft: ChurchDraft(id: id, tradeName: 'Igreja Missionária Deus é Fiel', cnpj: '10207952000134', city: _maringa, district: _centro),
);

class _FakeChurchAdmin implements ChurchAdminRepository {
  List<ChurchDetails> stored = [
    _church(1, 'Sede - Rolândia', headquarters: true, users: 2),
    _church(2, 'Filial - Cambé'),
    _church(3, 'Filial - Arapongas', users: 1),
  ];
  final saved = <ChurchDraft>[];
  final activeCalls = <({int id, bool active})>[];
  AppException? saveError;

  @override
  Future<Result<List<ChurchDetails>>> list() async => Result.ok(stored);

  @override
  Future<Result<ChurchDetails>> save(ChurchDraft draft) async {
    saved.add(draft);
    if (saveError case final error?) return Result.error(error);
    return Result.ok(ChurchDetails(id: draft.id ?? 50, name: 'Filial - ${draft.city?.name}', headquarters: false, active: true, draft: draft));
  }

  @override
  Future<Result<ChurchDetails>> setActive(int churchId, {required bool active}) async {
    activeCalls.add((id: churchId, active: active));
    final current = stored.firstWhere((church) => church.id == churchId);
    final updated = ChurchDetails(id: current.id, name: current.name, headquarters: current.headquarters, active: active, draft: current.draft);
    stored = [for (final church in stored) church.id == churchId ? updated : church];
    return Result.ok(updated);
  }
}

class _FakeLookup implements LookupRepository {
  CepAddress? cepResult = const CepAddress(postalCode: '87060420', streetType: StreetType.street, street: 'Universo', district: 'Centro', city: 'Maringá', state: 'PR', cityId: 7, districtId: 70);

  @override
  Future<Result<List<CityOption>>> cities(String text) async => const Result.ok([_maringa]);

  @override
  Future<Result<List<NamedOption>>> districts(int cityId) async => const Result.ok([_centro]);

  @override
  Future<Result<NamedOption>> createDistrict(int cityId, String name) async => Result.ok(NamedOption(id: 80, name: name));

  @override
  Future<Result<CepAddress>> cep(String postalCode) async => cepResult == null ? Result.error(const NotFoundException()) : Result.ok(cepResult!);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

void main() {
  late _FakeChurchAdmin repository;
  late ChurchContextNotifier churchContext;

  Future<ChurchesViewModel> listViewModel() async {
    repository = _FakeChurchAdmin();
    churchContext = ChurchContextNotifier(churchRepository: FakeChurchRepository(), sessionNotifier: sessionSignedInAs(admin));
    final viewModel = ChurchesViewModel(repository: repository, churchContext: churchContext);
    await viewModel.load.execute();
    return viewModel;
  }

  ChurchFormViewModel formViewModel({ChurchDetails? church}) {
    repository = _FakeChurchAdmin();
    return ChurchFormViewModel(repository: repository, lookup: _FakeLookup(), members: FakeMemberSearchRepository(), church: church);
  }

  group('Lista', () {
    test('carrega a sede e as filiais; a sede e quem tem usuários ativos não se desativam', () async {
      final viewModel = await listViewModel();
      expect(viewModel.churches.map((church) => church.name), ['Sede - Rolândia', 'Filial - Cambé', 'Filial - Arapongas']);
      expect([for (final church in viewModel.churches) church.canDeactivate], [false, true, false]);
    });

    test('desativar troca a linha', () async {
      final viewModel = await listViewModel();
      await viewModel.setActive.execute((church: viewModel.churches[1], active: false));
      expect(repository.activeCalls.single, (id: 2, active: false));
      expect(viewModel.churches[1].active, isFalse);
    });

    test('salvar no formulário fecha e põe a igreja nova na lista', () async {
      final viewModel = await listViewModel();
      viewModel.openNew();
      expect(viewModel.form, (church: null));
      viewModel.closeForm(saved: _church(50, 'Filial - Maringá'));
      expect(viewModel.form, isNull);
      expect(viewModel.churches.last.name, 'Filial - Maringá');
    });
  });

  group('Formulário', () {
    test('CNPJ: dígitos verificadores', () {
      expect(ChurchFormViewModel.isValidCnpj('10207952000134'), isTrue);
      expect(ChurchFormViewModel.isValidCnpj('11222333000181'), isTrue);
      expect(ChurchFormViewModel.isValidCnpj('11222333000182'), isFalse);
      expect(ChurchFormViewModel.isValidCnpj('11111111111111'), isFalse);
    });

    test('erros só depois de tentar salvar; nada vai para a API', () async {
      final viewModel = formViewModel();
      expect(viewModel.errors, isEmpty);
      await viewModel.save.execute();

      expect(viewModel.errors.keys, containsAll(['tradeName', 'legalName', 'cnpj', 'openingDate', 'address.postalCode', 'address.district']));
      expect(repository.saved, isEmpty);

      viewModel.update((draft) => draft.copyWith(tradeName: 'Igreja'), field: 'tradeName');
      expect(viewModel.errorOf('tradeName'), isNull, reason: 'corrigido, o erro some');
    });

    test('fim do alvará antes do início e a mesma pessoa em dois cargos', () async {
      final viewModel = formViewModel();
      const ana = SpouseOption(id: 10, name: 'Ana');
      viewModel.update(
        (_) => _validDraft.withPermitEndDate(DateTime(2023)).withOfficer(ChurchOffice.president, ana).withOfficer(ChurchOffice.firstTreasurer, ana),
      );
      await viewModel.save.execute();
      expect(viewModel.errorOf('permitEndDate'), 'O fim não pode ser antes do início');
      expect(viewModel.errorOf('firstTreasurerId'), 'Esta pessoa já tem outro cargo na diretoria');
      expect(viewModel.errorOf('presidentId'), isNull);
    });

    test('válido: envia o rascunho com a diretoria', () async {
      final viewModel = formViewModel();
      viewModel.update((_) => _validDraft.withOfficer(ChurchOffice.president, const SpouseOption(id: 10, name: 'Ana')));
      await viewModel.save.execute();

      expect(viewModel.save.result, isA<Ok<ChurchDetails>>());
      expect(repository.saved.single.officers[ChurchOffice.president]?.id, 10);
      expect(repository.saved.single.cnpj, '11.222.333/0001-81');
    });

    test('erro de campo vindo da API aparece no campo', () async {
      final viewModel = formViewModel();
      repository.saveError = const ValidationException('Revise os campos destacados.', fields: {'cnpj': 'Já existe uma igreja com este CNPJ.'});
      viewModel.update((_) => _validDraft);
      await viewModel.save.execute();
      expect(viewModel.errorOf('cnpj'), 'Já existe uma igreja com este CNPJ.');

      viewModel.update((draft) => draft.copyWith(cnpj: '10.207.952/0001-34'), field: 'cnpj');
      expect(viewModel.errorOf('cnpj'), isNull);
    });

    test('o CEP preenche rua, cidade e bairro', () async {
      final viewModel = formViewModel();
      viewModel.update((draft) => draft.copyWith(postalCode: '87060-420'));
      await viewModel.lookupCep.execute();

      expect(viewModel.draft.streetName, 'Universo');
      expect(viewModel.draft.city, const CityOption(id: 7, name: 'Maringá', state: 'PR'));
      expect(viewModel.draft.district, _centro);
      expect(viewModel.textRevision, 1);
    });

    test('trocar a cidade apaga o bairro', () {
      final viewModel = formViewModel(church: _church(2, 'Filial - Cambé'));
      expect(viewModel.draft.district, _centro);
      viewModel.setCity(const CityOption(id: 8, name: 'Cambé'));
      expect(viewModel.draft.district, isNull);
    });
  });

  group('Tela', () {
    Future<ChurchesViewModel> pumpScreen(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1600, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late ChurchesViewModel viewModel;
      await tester.runAsync(() async => viewModel = await listViewModel());
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            Provider<ChurchAdminRepository>.value(value: repository),
            Provider<LookupRepository>.value(value: _FakeLookup()),
            Provider<MemberRepository>.value(value: FakeMemberSearchRepository()),
          ],
          child: MaterialApp(
            home: Scaffold(body: ChurchesScreen(viewModel: viewModel)),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return viewModel;
    }

    testWidgets('lista as igrejas; Desativar só onde pode', (tester) async {
      await pumpScreen(tester);
      expect(find.text('Sede - Rolândia'), findsOneWidget);
      expect(find.text('Filial - Cambé'), findsOneWidget);

      final buttons = tester.widgetList<OutlinedButton>(find.widgetWithText(OutlinedButton, 'Desativar')).toList();
      expect([for (final button in buttons) button.onPressed != null], [false, true, false]);
    });

    testWidgets('desativar pede confirmação; reativar é direto', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Desativar').at(1));
      await tester.pumpAndSettle();
      expect(find.text('Desativar Filial - Cambé?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Desativar'));
      await tester.pumpAndSettle();

      expect(repository.activeCalls.single, (id: 2, active: false));
      expect(find.text('Desativada'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Reativar'));
      await tester.pumpAndSettle();
      expect(repository.activeCalls.last, (id: 2, active: true));
    });

    testWidgets('"Nova igreja" abre o formulário; salvar sem dados mostra os erros', (tester) async {
      await pumpScreen(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Nova igreja'));
      await tester.pumpAndSettle();
      expect(find.text('Nova igreja (filial)'), findsOneWidget);
      expect(find.text('DIRETORIA'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Salvar'));
      await tester.pumpAndSettle();
      expect(find.text('Informe o CNPJ'), findsOneWidget);
      expect(repository.saved, isEmpty);

      await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
      await tester.pumpAndSettle();
      expect(find.text('Filial - Cambé'), findsOneWidget, reason: 'sem mudanças: volta direto para a lista');
    });
  });
}
