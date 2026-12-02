import 'package:dio/dio.dart';
import 'package:echurch_desktop/data/services/api/model/event/event_api_model.dart';
import 'package:retrofit/retrofit.dart';

part 'event_api.g.dart';

/// Eventos (`ChurchEventResource`): ler qualquer usuário; cadastrar, alterar, encerrar e conferir encontros só
/// Secretaria/Administrador.
@RestApi()
abstract class EventApi {
  factory EventApi(Dio dio) = _EventApi;

  /// `churchId` nulo = todas as igrejas do alcance; `inactive` traz os encerrados.
  @GET('/v1/events')
  Future<List<EventApiModel>> list({@Query('churchId') int? churchId, @Query('inactive') bool? inactive});

  /// A agenda do período (`yyyy-MM-dd`, até 62 dias), com as repetições expandidas.
  @GET('/v1/events/agenda')
  Future<List<OccurrenceApiModel>> agenda({@Query('churchId') int? churchId, @Query('from') required String from, @Query('to') required String to});

  /// Os encontros do evento (ainda não salvo) com os existentes; `ignoreId`: o próprio, na alteração.
  @POST('/v1/events/conflicts')
  Future<ConflictsApiModel> conflicts(@Body() EventInput request, {@Query('ignoreId') int? ignoreId});

  @POST('/v1/events')
  Future<EventApiModel> create(@Body() EventInput request);

  @PUT('/v1/events/{id}')
  Future<EventApiModel> update(@Path('id') int id, @Body() EventInput request);

  @PUT('/v1/events/{id}/active')
  Future<EventApiModel> setActive(@Path('id') int id, @Body() EventActiveInput request);
}
