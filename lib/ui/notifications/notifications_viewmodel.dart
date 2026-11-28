import 'dart:async';

import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/command.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/data/repositories/notification/notification_repository.dart';
import 'package:echurch_desktop/domain/models/notification/app_notification.dart';
import 'package:echurch_desktop/ui/dashboard/dashboard_viewmodel.dart';
import 'package:flutter/foundation.dart';

/// Notificações do sino (Secretaria e Administrador; os demais não buscam). Busca ao entrar, ao voltar para a
/// tela inicial e a cada [refreshEvery]; o sino mostra [count] e a tela "Notificações" a lista.
class NotificationsViewModel({
  required final NotificationRepository _repository,
  required final AuthSessionNotifier _session,
  required final DashboardViewModel _navigation,
  final Duration refreshEvery = const Duration(minutes: 15),
}) extends ChangeNotifier implements ViewModelInitializable {
  final _log = AppLogger('NotificationsViewModel');

  late final load = Command0<void>(_load);
  late final dismiss = Command1<void, AppNotification>(_dismiss);

  var _items = const <AppNotification>[];
  Timer? _timer;
  late String _lastNavItem = _navigation.selectedNavItem;

  @override
  void init() {
    if (!enabled) return;
    _navigation.addListener(_onNavigation);
    // Duration.zero: sem atualização periódica (testes).
    if (refreshEvery > Duration.zero) _timer = Timer.periodic(refreshEvery, (_) => load.execute());
    load.execute();
  }

  /// Só Secretaria e Administrador (a API recusa os demais).
  bool get enabled => _session.user?.canManage ?? false;
  List<AppNotification> get items => _items;
  int get count => _items.length;

  /// Voltou para a tela inicial: busca de novo.
  void _onNavigation() {
    final current = _navigation.selectedNavItem;
    if (current == _lastNavItem) return;
    _lastNavItem = current;
    if (current == 'inicio' || current == DashboardViewModel.notificationsNavItem) load.execute();
  }

  Future<Result<void>> _load() async {
    if (!enabled) return Result.done;
    try {
      switch (await _repository.list()) {
        case Ok<List<AppNotification>>(:final value):
          _items = value;
          return Result.done;
        case Error<List<AppNotification>>(:final error):
          _log.error('Falha ao carregar as notificações', error: error, stackTrace: error.stackTrace);
          return Result.error(error);
      }
    } finally {
      notifyListeners();
    }
  }

  Future<Result<void>> _dismiss(AppNotification notification) async {
    final result = await _repository.dismiss(notification.key);
    switch (result) {
      case Ok():
        _log.info('Notificação dispensada: ${notification.key}');
        _items = [
          for (final item in _items)
            if (item.key != notification.key) item,
        ];
        notifyListeners();
      case Error(:final error):
        _log.error('Falha ao dispensar a notificação', error: error, stackTrace: error.stackTrace);
    }
    return result;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _navigation.removeListener(_onNavigation);
    load.dispose();
    dismiss.dispose();
    super.dispose();
  }
}
