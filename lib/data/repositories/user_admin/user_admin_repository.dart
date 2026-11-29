import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/user/managed_user.dart';

abstract interface class UserAdminRepository {
  Future<Result<List<ManagedUser>>> list();

  /// Cadastra um usuário (só Administrador): ativo, com senha provisória e troca no primeiro acesso.
  Future<Result<CreatedUser>> create(NewUser user);

  /// Define uma senha provisória e obriga a troca no próximo acesso.
  /// [temporaryPassword] nulo: o backend gera uma senha forte.
  Future<Result<PasswordReset>> resetPassword({required int userId, String? temporaryPassword});

  /// Ativa ou desativa o usuário (desativar encerra as sessões dele). Devolve o usuário atualizado.
  Future<Result<ManagedUser>> setActive({required int userId, required bool active});

  /// Troca o login e o nome. Trocar o login encerra as sessões do usuário (ele entra de novo, com a mesma senha).
  Future<Result<ManagedUser>> updateProfile({required int userId, required String login, required String name});

  /// Troca a igreja (sede ou filial) do usuário. Devolve o usuário atualizado.
  Future<Result<ManagedUser>> setChurch({required int userId, required int churchId});

  /// Liga o usuário ao cadastro de membro dele ([personId] nulo desfaz). Devolve o usuário atualizado.
  Future<Result<ManagedUser>> setPerson({required int userId, int? personId});

  /// Troca os grupos do usuário. Devolve o usuário atualizado.
  Future<Result<ManagedUser>> updateGroups({required int userId, required Set<int> groupIds});
}
