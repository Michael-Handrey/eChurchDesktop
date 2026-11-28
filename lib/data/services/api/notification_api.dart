import 'package:dio/dio.dart';
import 'package:echurch_desktop/data/services/api/model/notification/notification_api_model.dart';
import 'package:retrofit/retrofit.dart';

part 'notification_api.g.dart';

/// Notificações (`NotificationResource`): só Secretaria e Administrador.
@RestApi()
abstract class NotificationApi {
  factory NotificationApi(Dio dio) = _NotificationApi;

  @GET('/v1/notifications')
  Future<List<NotificationApiModel>> list();

  @POST('/v1/notifications/dismiss')
  Future<void> dismiss(@Body() NotificationDismissInput request);
}
