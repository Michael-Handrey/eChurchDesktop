import 'package:echurch_core/core/exceptions/app_exception.dart';
import 'package:echurch_core/core/result.dart';
import 'package:echurch_core/domain/models/user/managed_user.dart';
import 'package:echurch_desktop/ui/users/users_viewmodel.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:echurch_core/testing/user_admin_fakes.dart';

void main() {
  late FakeUserAdminRepository repository;
  late FakeGroupAdminRepository groupRepository;
  late UsersViewModel viewModel;

  setUp(() async {
    repository = FakeUserAdminRepository();
    groupRepository = FakeGroupAdminRepository();
    viewModel = UsersViewModel(
      userAdminRepository: repository,
      groupAdminRepository: groupRepository,
      churchRepository: FakeChurchRepository(),
      memberRepository: FakeMemberSearchRepository(),
      sessionNotifier: sessionSignedInAs(admin),
    );
    await viewModel.load.execute();
  });

  test('carrega os usuários com grupos legíveis e marca o próprio usuário', () {
    expect(viewModel.rows, hasLength(3));
    final maria = viewModel.rows.firstWhere((row) => row.user.login == 'maria');
    expect(maria.groupsLabel, 'Secretaria, Usuário');
    expect(maria.isCurrentUser, isFalse);
    expect(viewModel.rows.firstWhere((row) => row.user.login == 'admin').isCurrentUser, isTrue);
  });

  test('busca por nome ou login, sem diferenciar maiúsculas', () {
    viewModel.setSearch('MARIA');
    expect(viewModel.rows.map((row) => row.user.login), ['maria']);
    viewModel.setSearch('joa');
    expect(viewModel.rows.map((row) => row.user.login), ['joao']);
    viewModel.setSearch('');
    expect(viewModel.rows, hasLength(3));
  });

  test('redefinir com senha gerada não envia senha e marca "senha provisória" na lista', () async {
    final maria = users[1];
    await viewModel.resetPassword.execute((user: maria, password: null));

    expect(repository.resetCalls.single, (userId: 2, temporaryPassword: null));
    expect(viewModel.resetPassword.result, isA<Ok<PasswordReset>>());
    expect(viewModel.rows.firstWhere((row) => row.user.id == 2).user.firstAccess, isTrue);
    expect(viewModel.rows.firstWhere((row) => row.user.id == 3).user.firstAccess, isFalse);
  });

  test('redefinir com senha escolhida envia a senha digitada', () async {
    await viewModel.resetPassword.execute((user: users[1], password: 'Escolhida@2026'));

    expect(repository.resetCalls.single.temporaryPassword, 'Escolhida@2026');
    final reset = (viewModel.resetPassword.result! as Ok<PasswordReset>).value;
    expect(reset.temporaryPassword, 'Escolhida@2026');
  });

  test('erro do backend chega à tela e não marca a lista', () async {
    repository.resetError = const ValidationException('A nova senha precisa ter um número.');
    await viewModel.resetPassword.execute((user: users[1], password: 'semnumero@A'));

    expect(viewModel.resetPassword.result, isA<Error<PasswordReset>>());
    expect(viewModel.rows.firstWhere((row) => row.user.id == 2).user.firstAccess, isFalse);
  });

  test('regras da senha usam o login de quem vai receber a senha', () {
    final maria = users[1];
    expect(viewModel.acceptsPassword('Maria@2026x', maria), isFalse, reason: 'contém o login "maria"');
    expect(viewModel.acceptsPassword('Prov1s@ria', maria), isTrue);
  });

  test('falha ao listar fica no resultado do comando', () async {
    repository.listError = const NetworkException();
    await viewModel.load.execute();
    expect(viewModel.load.result, isA<Error<void>>());
  });

  test('falha ao listar os grupos também falha a carga', () async {
    groupRepository.listError = const NetworkException();
    await viewModel.load.execute();
    expect(viewModel.load.result, isA<Error<void>>());
  });

  test('opções de grupo mostram o nome amigável e as permissões', () {
    final options = viewModel.groupOptions;
    expect(options.map((option) => option.label), ['Administrador', 'Secretaria', 'Usuário']);
    expect(options.first.permissionsLabel, 'Administração');
  });

  test('trocar grupos atualiza a linha do usuário', () async {
    await viewModel.updateAccess.execute((user: users[2], login: null, name: null, churchId: users[2].churchId, personId: null, groupIds: {3, 2}));

    expect(repository.groupCalls.single.userId, 3);
    expect(repository.groupCalls.single.groupIds, {3, 2});
    expect(viewModel.updateAccess.result, isA<Ok<void>>());
    expect(viewModel.rows.firstWhere((row) => row.user.id == 3).groupsLabel, 'Secretaria, Usuário');
  });

  test('filtra por grupo e por "sem grupo", junto com a busca', () async {
    viewModel.setGroupFilter(const InGroup(2)); // USUARIO
    expect(viewModel.rows.map((row) => row.user.login), ['maria', 'joao']);
    expect(viewModel.isFiltering, isTrue);

    viewModel.setSearch('jo');
    expect(viewModel.rows.map((row) => row.user.login), ['joao']);

    viewModel.setSearch('');
    viewModel.setGroupFilter(const WithoutGroup());
    expect(viewModel.rows, isEmpty);

    await viewModel.updateAccess.execute((user: users[2], login: null, name: null, churchId: users[2].churchId, personId: null, groupIds: {}));
    expect(viewModel.rows.map((row) => row.user.login), ['joao']);

    viewModel.setGroupFilter(const AllGroups());
    expect(viewModel.rows, hasLength(3));
    expect(viewModel.isFiltering, isFalse);
  });

  test('filtra por igreja; opções com a sede primeiro', () {
    expect(viewModel.churchFilterOptions.map((option) => option.label), ['Todas as igrejas', 'Sede - Rolândia', 'Filial - Londrina']);
    expect(viewModel.rows.firstWhere((row) => row.user.id == 2).churchLabel, 'Filial - Londrina');

    viewModel.setChurchFilter(1);
    expect(viewModel.rows.map((row) => row.user.login), ['admin', 'joao']);
    expect(viewModel.isFiltering, isTrue);

    viewModel.setGroupFilter(const InGroup(2)); // USUARIO, combinado com a igreja
    expect(viewModel.rows.map((row) => row.user.login), ['joao']);

    viewModel.setChurchFilter(null);
    viewModel.setGroupFilter(const AllGroups());
    expect(viewModel.rows, hasLength(3));
  });

  test('opções do filtro: todos, cada grupo e sem grupo', () {
    expect(viewModel.groupFilterOptions.map((option) => option.label), ['Todos os grupos', 'Administrador', 'Secretaria', 'Usuário', 'Sem grupo']);
  });

  test('grupo do filtro excluído volta para "todos" ao recarregar', () async {
    viewModel.setGroupFilter(const InGroup(3));
    groupRepository.stored = [
      for (final group in groupRepository.stored)
        if (group.id != 3) group,
    ];
    await viewModel.load.execute();
    expect(viewModel.groupFilter, const AllGroups());
  });

  test('desativar e reativar atualizam a linha', () async {
    await viewModel.setActive.execute((user: users[1], active: false));
    expect(repository.activeCalls.single, (userId: 2, active: false));
    expect(viewModel.rows.firstWhere((row) => row.user.id == 2).user.active, isFalse);

    await viewModel.setActive.execute((user: users[1], active: true));
    expect(viewModel.rows.firstWhere((row) => row.user.id == 2).user.active, isTrue);
  });

  test('erro ao trocar grupos (ex.: admin tirando o próprio acesso) não mexe na lista', () async {
    repository.groupsError = const ValidationException('Você não pode tirar o seu próprio acesso de administrador.');
    await viewModel.updateAccess.execute((user: users[0], login: null, name: null, churchId: users[0].churchId, personId: null, groupIds: {}));

    expect(viewModel.updateAccess.result, isA<Error<void>>());
    expect(viewModel.rows.firstWhere((row) => row.user.id == 1).groupsLabel, 'Administrador');
  });

  test('trocar a igreja envia só a igreja quando os grupos não mudam', () async {
    final joao = users[2];
    await viewModel.updateAccess.execute((user: joao, login: null, name: null, churchId: 3, personId: null, groupIds: {...joao.groupIds}));

    expect(repository.churchCalls.single, (userId: 3, churchId: 3));
    expect(repository.groupCalls, isEmpty);
    expect(viewModel.rows.firstWhere((row) => row.user.id == 3).churchLabel, 'Filial - Maringá');
  });

  test('igreja e grupos mudando juntos: as duas alterações são enviadas', () async {
    final joao = users[2];
    await viewModel.updateAccess.execute((user: joao, login: null, name: null, churchId: 2, personId: null, groupIds: {2, 3}));

    expect(repository.churchCalls.single.churchId, 2);
    expect(repository.groupCalls.single.groupIds, {2, 3});
    expect(viewModel.updateAccess.result, isA<Ok<void>>());
  });

  test('falha ao trocar a igreja não envia os grupos', () async {
    repository.churchError = const ValidationException('Igreja não encontrada. Atualize a lista e tente de novo.');
    final joao = users[2];
    await viewModel.updateAccess.execute((user: joao, login: null, name: null, churchId: 2, personId: null, groupIds: {2, 3}));

    expect(viewModel.updateAccess.result, isA<Error<void>>());
    expect(repository.groupCalls, isEmpty);
  });

  test('ligar ao membro envia só o membro; desligar envia nulo', () async {
    final joao = users[2];
    await viewModel.updateAccess.execute((user: joao, login: null, name: null, churchId: joao.churchId, personId: 10, groupIds: {...joao.groupIds}));

    expect(repository.personCalls.single, (userId: 3, personId: 10));
    expect(repository.churchCalls, isEmpty);
    expect(repository.groupCalls, isEmpty);
    final linked = viewModel.rows.firstWhere((row) => row.user.id == 3).user;
    expect(linked.personId, 10);

    await viewModel.updateAccess.execute((user: linked, login: null, name: null, churchId: linked.churchId, personId: null, groupIds: {...linked.groupIds}));
    expect(repository.personCalls.last, (userId: 3, personId: null));
  });

  test('busca de membros para ligar: pelo menos duas letras', () async {
    expect(await viewModel.searchMembers('j'), isEmpty);
    expect((await viewModel.searchMembers('joão')).single.name, 'João Pedro');
  });

  test('igrejas carregadas para o diálogo de acesso', () {
    expect(viewModel.churches.map((church) => church.name), ['Sede - Rolândia', 'Filial - Londrina', 'Filial - Maringá']);
  });

  group('cadastro de usuário', () {
    test('login: formato e repetido (sem diferenciar maiúsculas); vazio não reclama', () {
      expect(viewModel.loginProblem(''), isNull);
      expect(viewModel.loginProblem('ana.souza'), isNull);
      expect(viewModel.loginProblem('jo'), contains('De 3 a 50'));
      expect(viewModel.loginProblem('joão'), contains('De 3 a 50'));
      expect(viewModel.loginProblem('ana souza'), contains('De 3 a 50'));
      expect(viewModel.loginProblem(' MARIA '), 'Já existe um usuário com este login.');
    });

    test('igreja sugerida é a sede', () {
      expect(viewModel.defaultChurchId, 1);
    });

    test('regras da senha usam o login digitado', () {
      expect(viewModel.acceptsPasswordForLogin('Provisoria@2026', 'ana'), isTrue);
      expect(viewModel.acceptsPasswordForLogin('Ana.souza@2026', 'ana.souza'), isFalse, reason: 'a senha não pode ter o login');
    });

    test('cadastrar envia os dados e põe o usuário na lista, em ordem de nome', () async {
      const draft = NewUser(login: 'ana', name: 'Ana Lima', churchId: 2, groupIds: {2}, personId: 10);
      await viewModel.createUser.execute(draft);

      expect(repository.createCalls.single, draft);
      final created = (viewModel.createUser.result! as Ok<CreatedUser>).value;
      expect(created.access.temporaryPassword, 'Gerada@1234');
      expect(viewModel.rows.map((row) => row.user.name), ['Administrador', 'Ana Lima', 'João Souza', 'Maria Silva']);
      expect(viewModel.rows[1].groupsLabel, 'Usuário');
      expect(viewModel.loginProblem('ANA'), 'Já existe um usuário com este login.');
    });

    test('erro do backend chega à tela e não mexe na lista', () async {
      repository.createError = const ValidationException('Já existe um usuário com o login ana.');
      await viewModel.createUser.execute(const NewUser(login: 'ana', name: 'Ana', churchId: 1, groupIds: {2}));

      expect(viewModel.createUser.result, isA<Error<CreatedUser>>());
      expect(viewModel.rows, hasLength(3));
    });
  });

  group('login e nome de um usuário existente', () {
    test('envia login e nome só quando mudam; a linha é atualizada', () async {
      final joao = users[2];
      await viewModel.updateAccess.execute((user: joao, login: 'joao', name: 'João Souza', churchId: joao.churchId, personId: null, groupIds: {...joao.groupIds}));
      expect(repository.profileCalls, isEmpty, reason: 'nada mudou');

      await viewModel.updateAccess.execute((user: joao, login: ' joao.souza ', name: 'João P. Souza', churchId: joao.churchId, personId: null, groupIds: {...joao.groupIds}));
      expect(repository.profileCalls.single, (userId: 3, login: 'joao.souza', name: 'João P. Souza'));
      expect(viewModel.rows.map((row) => row.user.login), contains('joao.souza'));
      expect(repository.churchCalls, isEmpty);
      expect(repository.groupCalls, isEmpty);
    });

    test('falha no login/nome não envia o resto', () async {
      repository.profileError = const ValidationException('Já existe um usuário com o login maria.');
      final joao = users[2];
      await viewModel.updateAccess.execute((user: joao, login: 'maria2', name: 'João', churchId: 2, personId: null, groupIds: {...joao.groupIds}));

      expect(viewModel.updateAccess.result, isA<Error<void>>());
      expect(repository.churchCalls, isEmpty);
    });

    test('login repetido ignora o próprio usuário na edição', () {
      expect(viewModel.loginProblem('JOAO', editing: users[2]), isNull);
      expect(viewModel.loginProblem('maria', editing: users[2]), 'Já existe um usuário com este login.');
    });

    test('reconhece o usuário da sessão', () {
      expect(viewModel.isCurrentUser(users[0]), isTrue);
      expect(viewModel.isCurrentUser(users[1]), isFalse);
    });
  });
}
