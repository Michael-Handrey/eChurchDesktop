import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/system/system_info.dart';

/// Configurações > Geral: regras do sistema.
abstract interface class SystemRepository {
  /// Regras de idade em vigor (qualquer usuário).
  Future<Result<SystemRules>> rules();

  /// Grava as regras (só Administrador). Erros por campo: `ValidationException.fields`.
  Future<Result<SystemRules>> saveRules(SystemRules rules);
}
