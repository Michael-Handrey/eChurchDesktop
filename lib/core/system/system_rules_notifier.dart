import 'dart:async';

import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/system/system_repository.dart';
import 'package:echurch_desktop/domain/models/system/system_info.dart';
import 'package:flutter/foundation.dart';

/// Regras de idade em vigor (Configurações > Geral), carregadas da API ao entrar. Até chegar (ou se falhar),
/// valem os valores de antes: as telas sempre têm um número para mostrar, e a API confere de novo.
class SystemRulesNotifier({
  required final SystemRepository _repository,
  required final AuthSessionNotifier _sessionNotifier,
}) extends ChangeNotifier {
  final _log = AppLogger('SystemRulesNotifier');

  var _rules = SystemRules.defaults;
  String? _loadedFor;

  this {
    _sessionNotifier.addListener(_onSessionChanged);
    _onSessionChanged();
  }

  SystemRules get rules => _rules;

  /// Depois de o Administrador salvar: todas as telas passam a usar as novas.
  void update(SystemRules rules) {
    if (rules == _rules) return;
    _rules = rules;
    notifyListeners();
  }

  void _onSessionChanged() {
    final user = _sessionNotifier.user;
    if (user == null || user.firstAccess) {
      _loadedFor = null;
      return;
    }
    if (_loadedFor == user.login) return;
    _loadedFor = user.login;
    unawaited(_load());
  }

  Future<void> _load() async {
    switch (await _repository.rules()) {
      case Ok<SystemRules>(:final value):
        update(value);
      case Error<SystemRules>(:final error):
        _loadedFor = null;
        _log.warning('Não foi possível carregar as regras do sistema; valem as de antes', error: error, stackTrace: error.stackTrace);
    }
  }

  @override
  void dispose() {
    _sessionNotifier.removeListener(_onSessionChanged);
    super.dispose();
  }
}
