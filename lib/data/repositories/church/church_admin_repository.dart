import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/church/church_details.dart';

/// Cadastro de Igrejas (só Administrador; a API confere).
abstract interface class ChurchAdminRepository {
  /// Todas as igrejas, ativas e desativadas: a sede primeiro, depois as filiais.
  Future<Result<List<ChurchDetails>>> list();

  /// Cadastra ([ChurchDraft.id] nulo: filial da sede) ou altera. Erros por campo: `ValidationException.fields`
  /// com os nomes da API (`cnpj`, `address.district`, `presidentId`...).
  Future<Result<ChurchDetails>> save(ChurchDraft draft);

  /// Ativa ou desativa (a sede e igreja com usuários ativos não se desativam: mensagem da API).
  Future<Result<ChurchDetails>> setActive(int churchId, {required bool active});
}
