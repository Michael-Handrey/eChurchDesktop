import 'dart:async';

import 'package:echurch_desktop/core/church/church_context_notifier.dart';
import 'package:echurch_desktop/core/command.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/data/repositories/church/church_admin_repository.dart';
import 'package:echurch_desktop/domain/models/church/church_details.dart';
import 'package:flutter/foundation.dart';

/// Ativar ou desativar uma igreja.
typedef ChurchActiveChange = ({ChurchDetails church, bool active});

/// Cadastro de Igrejas (só Administrador): a lista (sede e filiais, ativas e desativadas), o formulário
/// (cadastrar ou editar, numa página no lugar da lista) e desativar/reativar. Igreja não é excluída.
/// Depois de qualquer mudança, o seletor da barra superior é recarregado (nomes e desativadas mudam).
class ChurchesViewModel({
  required final ChurchAdminRepository _repository,
  required final ChurchContextNotifier _churchContext,
}) extends ChangeNotifier implements ViewModelInitializable {
  final _log = AppLogger('ChurchesViewModel');

  late final load = Command0<void>(_load);
  late final setActive = Command1<ChurchDetails, ChurchActiveChange>(_setActive);

  var _churches = const <ChurchDetails>[];

  /// Formulário aberto: ({church: nulo}) cadastra; ({church: igreja}) edita. Nulo: mostra a lista.
  ({ChurchDetails? church})? _form;

  @override
  void init() => load.execute();

  List<ChurchDetails> get churches => _churches;
  ({ChurchDetails? church})? get form => _form;

  void openNew() {
    _form = (church: null);
    notifyListeners();
  }

  void openEdit(ChurchDetails church) {
    _form = (church: church);
    notifyListeners();
  }

  /// Volta para a lista; salvou ([saved]): troca a linha (ou acrescenta) e recarrega o seletor.
  void closeForm({ChurchDetails? saved}) {
    _form = null;
    if (saved != null) _put(saved);
    notifyListeners();
  }

  Future<Result<void>> _load() async {
    try {
      switch (await _repository.list()) {
        case Ok<List<ChurchDetails>>(:final value):
          _churches = value;
          return Result.done;
        case Error<List<ChurchDetails>>(:final error):
          _log.error('Falha ao carregar as igrejas', error: error, stackTrace: error.stackTrace);
          return Result.error(error);
      }
    } finally {
      notifyListeners();
    }
  }

  Future<Result<ChurchDetails>> _setActive(ChurchActiveChange change) async {
    final result = await _repository.setActive(change.church.id, active: change.active);
    switch (result) {
      case Ok<ChurchDetails>(:final value):
        _log.info('Igreja ${value.id} ${change.active ? 'reativada' : 'desativada'}');
        _put(value);
        notifyListeners();
      case Error<ChurchDetails>(:final error):
        _log.error('Falha ao ${change.active ? 'reativar' : 'desativar'} a igreja ${change.church.id}', error: error, stackTrace: error.stackTrace);
    }
    return result;
  }

  /// Troca a igreja na lista (ou acrescenta, se é nova) e avisa o seletor da barra superior.
  void _put(ChurchDetails church) {
    final exists = _churches.any((item) => item.id == church.id);
    _churches = exists ? [for (final item in _churches) item.id == church.id ? church : item] : [..._churches, church];
    unawaited(_churchContext.reload());
  }

  @override
  void dispose() {
    load.dispose();
    setActive.dispose();
    super.dispose();
  }
}
