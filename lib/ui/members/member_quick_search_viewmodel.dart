import 'dart:async';

import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/command.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/child/child_repository.dart';
import 'package:echurch_desktop/data/repositories/member/member_repository.dart';
import 'package:echurch_desktop/domain/models/child/child.dart';
import 'package:echurch_desktop/domain/models/member/member.dart';
import 'package:flutter/foundation.dart';

/// Busca rápida da barra superior: acha um membro pelo nome, telefone ou (Secretaria/Administrador)
/// CPF, em todas as igrejas que o usuário alcança e em qualquer situação. Mostra até [maxResults];
/// clicar abre a ficha. Secretaria/Administrador também acham as crianças e adolescentes ativos (pelo nome
/// da criança ou de um responsável), num grupo à parte.
class MemberQuickSearchViewModel({
  required final MemberRepository _repository,
  required final ChildRepository _children,
  required final AuthSessionNotifier _session,
}) extends ChangeNotifier {
  static const maxResults = 8;
  static const minLength = 2;
  static const _debounce = Duration(milliseconds: 300);

  final _log = AppLogger('MemberQuickSearchViewModel');

  late final details = Command1<MemberDetails, int>(_details);

  var _query = '';
  var _results = const <MemberRow>[];
  var _total = 0;
  var _childResults = const <ChildRow>[];
  var _childTotal = 0;
  var _loading = false;
  Object? _error;
  var _requestId = 0;
  Timer? _timer;

  String get query => _query;
  List<MemberRow> get results => _results;

  /// Quantos membros a busca achou (pode passar de [maxResults]).
  int get total => _total;

  /// Crianças e adolescentes ativos (só Secretaria/Administrador).
  List<ChildRow> get childResults => _childResults;
  int get childTotal => _childTotal;

  /// Achou alguma coisa (membro ou criança).
  bool get hasResults => _results.isNotEmpty || _childResults.isNotEmpty;
  bool get loading => _loading;
  bool get hasError => _error != null;

  /// Já dá para buscar (texto com pelo menos [minLength] letras ou números).
  bool get isActive => _query.trim().length >= minLength;

  /// Secretaria/Administrador: busca também por CPF e vê a ficha completa.
  bool get canManage => _session.user?.canManage ?? false;

  String get hint => canManage ? 'Buscar membro ou criança por nome, CPF ou telefone  (Ctrl+K)' : 'Buscar membro por nome ou telefone  (Ctrl+K)';

  /// Espera a digitação parar para consultar a API.
  void setQuery(String value) {
    if (value == _query) return;
    _query = value;
    _timer?.cancel();
    if (!isActive) {
      _requestId++;
      _results = const [];
      _total = 0;
      _childResults = const [];
      _childTotal = 0;
      _loading = false;
      _error = null;
      notifyListeners();
      return;
    }
    _loading = true;
    notifyListeners();
    _timer = Timer(_debounce, _search);
  }

  void clear() => setQuery('');

  Future<void> _search() async {
    final id = ++_requestId;
    final text = _query.trim();
    final childSearch = canManage ? _children.search(text: text, size: maxResults) : null;
    final result = await _repository.search(text: text, size: maxResults);
    final childResult = await childSearch;
    if (id != _requestId) return; // chegou depois de uma busca mais nova
    switch (childResult) {
      case Ok<ChildPage>(:final value):
        _childResults = value.items;
        _childTotal = value.total;
      case Error<ChildPage>(:final error):
        _log.error('Falha na busca rápida de crianças', error: error, stackTrace: error.stackTrace);
        _childResults = const [];
        _childTotal = 0;
      case null:
        _childResults = const [];
        _childTotal = 0;
    }
    switch (result) {
      case Ok<MemberPage>(:final value):
        _results = value.items;
        _total = value.total;
        _error = null;
      case Error<MemberPage>(:final error):
        _log.error('Falha na busca rápida de membros', error: error, stackTrace: error.stackTrace);
        _results = const [];
        _total = 0;
        _error = error;
    }
    _loading = false;
    notifyListeners();
  }

  Future<Result<MemberDetails>> _details(int id) async {
    final result = await _repository.details(id);
    if (result case Error<MemberDetails>(:final error)) {
      _log.error('Falha ao carregar o membro $id', error: error, stackTrace: error.stackTrace);
    }
    return result;
  }

  @override
  void dispose() {
    _timer?.cancel();
    details.dispose();
    super.dispose();
  }
}
