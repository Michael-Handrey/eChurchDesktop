import 'package:echurch_desktop/config/environment.dart';
import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/command.dart';
import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/system/system_rules_notifier.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/data/repositories/system/system_repository.dart';
import 'package:echurch_desktop/domain/models/system/system_info.dart';
import 'package:flutter/foundation.dart';

/// Configurações > Geral: "Sobre o sistema" (versão do app) e "Regras do sistema" (todos veem; só o
/// Administrador altera).
class GeneralViewModel({
  required final SystemRepository _repository,
  required final SystemRulesNotifier _systemRules,
  required final AuthSessionNotifier _session,
}) extends ChangeNotifier implements ViewModelInitializable {
  final _log = AppLogger('GeneralViewModel');

  late final saveRules = Command1<SystemRules, SystemRules>(_saveRules);

  var _fieldErrors = const <String, String>{};

  @override
  void init() {
    _systemRules.addListener(notifyListeners);
  }

  bool get isAdmin => _session.user?.isAdmin ?? false;
  String get appVersion => Environment.appVersion;
  SystemRules get rules => _systemRules.rules;

  /// Erro de cada campo das regras (da API); some quando o campo muda.
  String? errorOf(String field) => _fieldErrors[field];

  void clearError(String field) {
    if (!_fieldErrors.containsKey(field)) return;
    _fieldErrors = {..._fieldErrors}..remove(field);
    notifyListeners();
  }

  /// O mesmo que a API confere: criança até X < Tornar membro a partir de Y <= maioridade Z (16 a 21).
  static Map<String, String> validate({int? childMaxAge, int? memberMinAge, int? adultAge}) => {
    if (adultAge == null) 'adultAge': 'Informe a maioridade' else if (adultAge < 16 || adultAge > 21) 'adultAge': 'De 16 a 21 anos',
    if (memberMinAge == null) 'memberMinAge': 'Informe a idade' else if (memberMinAge < 1 || (adultAge != null && memberMinAge > adultAge)) 'memberMinAge': 'De 1 ano até a maioridade',
    if (childMaxAge == null) 'childMaxAge': 'Informe a idade' else if (childMaxAge < 0 || (memberMinAge != null && childMaxAge >= memberMinAge)) 'childMaxAge': 'Menor que a idade de Tornar membro',
  };

  Future<Result<SystemRules>> _saveRules(SystemRules rules) async {
    final result = await _repository.saveRules(rules);
    switch (result) {
      case Ok<SystemRules>(:final value):
        _log.info('Regras do sistema: criança até ${value.childMaxAge}, membro a partir de ${value.memberMinAge}, maioridade ${value.adultAge}');
        _fieldErrors = const {};
        _systemRules.update(value);
      case Error<SystemRules>(:final error):
        _log.error('Falha ao salvar as regras do sistema', error: error, stackTrace: error.stackTrace);
        _fieldErrors = switch (error) {
          ValidationException(:final fields) => fields,
          _ => const {},
        };
    }
    notifyListeners();
    return result;
  }

  @override
  void dispose() {
    _systemRules.removeListener(notifyListeners);
    saveRules.dispose();
    super.dispose();
  }
}
