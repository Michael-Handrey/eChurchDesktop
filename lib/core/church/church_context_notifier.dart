import 'dart:async';

import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/church/church_repository.dart';
import 'package:echurch_desktop/domain/models/church/church_summary.dart';
import 'package:flutter/foundation.dart';

/// Igreja em uso no sistema (seletor da barra superior). Começa na igreja do usuário logado;
/// as telas que listam dados por igreja (membros, relatórios...) seguem a escolhida aqui.
///
/// Quem pode trocar: quem alcança mais de uma igreja. A API devolve só as igrejas do alcance
/// de cada um ("sede supervisiona"): administrador e secretaria da sede trocam entre sede e
/// filiais; os demais (secretaria de filial, usuário só de consulta) ficam na própria igreja.
class ChurchContextNotifier({
  required final ChurchRepository _churchRepository,
  required final AuthSessionNotifier _sessionNotifier,
}) extends ChangeNotifier {
  final _log = AppLogger('ChurchContextNotifier');

  /// Todas as do alcance, com as desativadas.
  List<ChurchSummary> _all = const [];
  int? _selectedId;
  String? _loadedFor;
  int? _userChurchId;

  this {
    _sessionNotifier.addListener(_onSessionChanged);
    _onSessionChanged();
  }

  /// As ativas: o seletor e as escolhas de cadastro novo.
  List<ChurchSummary> get churches => [
    for (final church in _all)
      if (church.active) church,
  ];

  /// Escolhas para um registro que já é da igreja [currentId]: as ativas e, se ela estiver desativada, ela
  /// também (marcada), para não perder o valor ao editar.
  List<ChurchSummary> choicesFor(int? currentId) => [
    for (final church in _all)
      if (church.active || church.id == currentId) church,
  ];

  /// Busca a lista de novo (depois do cadastro de Igrejas: nomes e igrejas desativadas mudam).
  Future<void> reload() async {
    if (_loadedFor == null) return;
    await _load(_selectedId ?? _userChurchId);
  }

  ChurchSummary? get selected => churches.where((church) => church.id == _selectedId).firstOrNull;

  bool get canSwitch => churches.length > 1;

  void select(int churchId) {
    if (!canSwitch || churchId == _selectedId || !churches.any((church) => church.id == churchId)) return;
    _selectedId = churchId;
    _log.info('Igreja em uso: ${selected?.name}');
    notifyListeners();
  }

  void _onSessionChanged() {
    final user = _sessionNotifier.user;

    // Sem sessão (ou na troca de senha provisória, quando a API ainda recusa o resto): limpa.
    if (user == null || user.firstAccess) {
      if (_loadedFor == null && _all.isEmpty) return;
      _loadedFor = null;
      _all = const [];
      _selectedId = null;
      notifyListeners();
      return;
    }

    if (_loadedFor == user.login) return;
    _loadedFor = user.login;
    _userChurchId = user.churchId;
    unawaited(_load(user.churchId));
  }

  Future<void> _load(int? userChurchId) async {
    switch (await _churchRepository.list()) {
      case Ok<List<ChurchSummary>>(:final value):
        _all = value;
        final active = churches;
        _selectedId = active.any((church) => church.id == userChurchId) ? userChurchId : active.firstOrNull?.id;
      case Error<List<ChurchSummary>>(:final error):
        // Sem a lista, o seletor fica vazio; tenta de novo no próximo login.
        _loadedFor = null;
        _log.warning('Não foi possível carregar as igrejas', error: error, stackTrace: error.stackTrace);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _sessionNotifier.removeListener(_onSessionChanged);
    super.dispose();
  }
}
