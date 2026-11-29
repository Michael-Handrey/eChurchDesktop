import 'package:echurch_desktop/core/church/church_context_notifier.dart';
import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/system/system_rules_notifier.dart';
import 'package:echurch_desktop/data/repositories/system/system_repository.dart';
import 'package:echurch_desktop/domain/models/auth/auth_session.dart';
import 'package:echurch_desktop/domain/models/child/child.dart';
import 'package:echurch_desktop/domain/models/system/system_info.dart';
import 'package:echurch_desktop/ui/members/members_viewmodel.dart';
import 'package:echurch_desktop/ui/settings/general_screen.dart';
import 'package:echurch_desktop/ui/settings/general_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/user_admin_fakes.dart';

class _FakeSystem implements SystemRepository {
  SystemRules stored = SystemRules.defaults;
  final saved = <SystemRules>[];
  AppException? saveError;

  @override
  Future<Result<SystemRules>> rules() async => Result.ok(stored);

  @override
  Future<Result<SystemRules>> saveRules(SystemRules rules) async {
    saved.add(rules);
    if (saveError case final error?) return Result.error(error);
    stored = SystemRules(childMaxAge: rules.childMaxAge, memberMinAge: rules.memberMinAge, adultAge: rules.adultAge, updatedAt: DateTime(2026, 11, 29), updatedBy: 'Administrador');
    return Result.ok(stored);
  }
}

void main() {
  late _FakeSystem repository;
  late SystemRulesNotifier notifier;

  Future<GeneralViewModel> viewModelFor(AuthSessionUser user) async {
    repository = _FakeSystem();
    final session = sessionSignedInAs(user);
    notifier = SystemRulesNotifier(repository: repository, sessionNotifier: session);
    final viewModel = GeneralViewModel(repository: repository, systemRules: notifier, session: session)..init();
    await pumpEventQueue();
    return viewModel;
  }

  group('Regras', () {
    test('coerência: criança < Tornar membro <= maioridade (16 a 21)', () {
      expect(GeneralViewModel.validate(childMaxAge: 10, memberMinAge: 12, adultAge: 18), isEmpty);
      expect(GeneralViewModel.validate(childMaxAge: 12, memberMinAge: 12, adultAge: 18).keys, ['childMaxAge']);
      expect(GeneralViewModel.validate(childMaxAge: 10, memberMinAge: 19, adultAge: 18).keys, ['memberMinAge']);
      expect(GeneralViewModel.validate(childMaxAge: 10, memberMinAge: 12, adultAge: 22).keys, ['adultAge']);
      expect(GeneralViewModel.validate().keys, containsAll(['childMaxAge', 'memberMinAge', 'adultAge']));
    });

    test('salvar passa a valer em todo o app', () async {
      final viewModel = await viewModelFor(admin);
      await viewModel.saveRules.execute(const SystemRules(childMaxAge: 11, memberMinAge: 13, adultAge: 21));

      expect(repository.saved.single.adultAge, 21);
      expect(notifier.rules.adultAge, 21);
      expect(notifier.rules.childrenMaxAge, 20);
      expect(notifier.rules.updatedBy, 'Administrador');
    });

    test('erro de campo da API fica no campo', () async {
      final viewModel = await viewModelFor(admin);
      repository.saveError = const ValidationException('Revise os campos destacados.', fields: {'adultAge': 'A maioridade vai de 16 a 21 anos.'});
      await viewModel.saveRules.execute(const SystemRules(adultAge: 30));
      expect(viewModel.errorOf('adultAge'), 'A maioridade vai de 16 a 21 anos.');
      expect(notifier.rules, SystemRules.defaults, reason: 'não mudou');
      viewModel.clearError('adultAge');
      expect(viewModel.errorOf('adultAge'), isNull);
    });

    test('as telas usam as regras: "Menores de N" e Tornar membro', () async {
      final session = sessionSignedInAs(secretary);
      final rules = SystemRulesNotifier(repository: _FakeSystem()..stored = const SystemRules(childMaxAge: 9, memberMinAge: 14, adultAge: 21), sessionNotifier: session);
      await pumpEventQueue();
      final members = MembersViewModel(
        repository: FakeMemberSearchRepository(),
        churchContext: ChurchContextNotifier(churchRepository: FakeChurchRepository(), sessionNotifier: session),
        session: session,
        systemRules: rules,
      );
      expect(members.rules.adultAge, 21);

      final child = ChildDetails(id: 1, name: 'Ana', birthDate: DateTime(2013), age: 13);
      expect(child.canBecomeMemberFrom(12), isTrue);
      expect(child.canBecomeMemberFrom(rules.rules.memberMinAge), isFalse, reason: 'agora só a partir de 14');
    });
  });

  group('Tela', () {
    Future<void> pump(WidgetTester tester, AuthSessionUser user) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      late GeneralViewModel viewModel;
      await tester.runAsync(() async => viewModel = await viewModelFor(user));
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: GeneralScreen(viewModel: viewModel)),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Sobre o sistema: só a versão e a autoria; sem preferências', (tester) async {
      await pump(tester, admin);
      expect(find.text('eChurch  ·  versão 1.0.0'), findsOneWidget);
      expect(find.text(GeneralScreen.developedBy), findsOneWidget);
      expect(find.textContaining('PREFERÊNCIAS'), findsNothing);
      expect(find.textContaining('Servidor'), findsNothing);
    });

    testWidgets('Administrador: regras editáveis; salvar envia', (tester) async {
      await pump(tester, admin);
      final save = find.widgetWithText(FilledButton, 'Salvar regras');
      expect(tester.widget<FilledButton>(save).onPressed, isNull, reason: 'nada mudou');
      await tester.enterText(find.byKey(const ValueKey('rules-adultAge')), '21');
      await tester.pump();
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(repository.saved.single.adultAge, 21);
      expect(find.text('Regras salvas. Valem a partir de agora.'), findsOneWidget);
    });

    testWidgets('Administrador: idade incoerente avisa no campo e não envia', (tester) async {
      await pump(tester, admin);
      await tester.enterText(find.byKey(const ValueKey('rules-childMaxAge')), '12');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Salvar regras'));
      await tester.pumpAndSettle();
      expect(find.text('Menor que a idade de Tornar membro'), findsOneWidget);
      expect(repository.saved, isEmpty);
    });

    testWidgets('a dica da maioridade aparece inteira (sem reticências)', (tester) async {
      await pump(tester, admin);
      final hint = tester.widget<TextField>(find.byKey(const ValueKey('rules-adultAge'))).decoration!;
      expect(hint.helperMaxLines, greaterThan(1));
      expect(find.textContaining('nome da mãe obrigatório'), findsOneWidget);
    });

    testWidgets('quem não é Administrador: regras só para ler', (tester) async {
      await pump(tester, secretary);
      expect(find.widgetWithText(FilledButton, 'Salvar regras'), findsNothing);
      expect(tester.widget<TextField>(find.byKey(const ValueKey('rules-adultAge'))).enabled, isFalse);
    });
  });
}
