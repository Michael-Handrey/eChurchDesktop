import 'package:dio/dio.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/services/api/mappers/dio_exception_mapper.dart';
import 'package:echurch_desktop/data/services/api/model/notification/notification_api_model.dart';
import 'package:echurch_desktop/data/services/api/notification_api.dart';
import 'package:echurch_desktop/domain/models/notification/app_notification.dart';

/// Notificações da Secretaria e do Administrador (calculadas pela API; somem quando resolvidas).
abstract interface class NotificationRepository {
  /// Mais recentes primeiro.
  Future<Result<List<AppNotification>>> list();

  /// Dispensa o caso (não volta).
  Future<Result<void>> dismiss(String key);
}

class NotificationRepositoryRemote({required final NotificationApi _api}) implements NotificationRepository {
  @override
  Future<Result<List<AppNotification>>> list() async {
    try {
      return Result.ok([for (final item in await _api.list()) _toDomain(item)]);
    } on DioException catch (e, st) {
      return Result.error(e.toAppException(st));
    }
  }

  @override
  Future<Result<void>> dismiss(String key) async {
    try {
      await _api.dismiss(NotificationDismissInput(key: key));
      return Result.done;
    } on DioException catch (e, st) {
      return Result.error(e.toAppException(st));
    }
  }

  static AppNotification _toDomain(NotificationApiModel model) => AppNotification(
    key: model.key,
    kind: NotificationKind.fromApi(model.type),
    title: (model.title ?? '').trim(),
    message: (model.message ?? '').trim(),
    date: DateTime.tryParse(model.date ?? ''),
    churchName: model.churchName,
    target: NotificationTarget.fromApi(model.target),
    targetId: model.targetId,
    dismissable: model.dismissable ?? false,
  );
}
