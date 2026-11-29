import 'package:dio/dio.dart';
import 'package:echurch_desktop/data/services/api/model/church/church_api_model.dart';
import 'package:echurch_desktop/data/services/api/model/church/church_summary_api_model.dart';
import 'package:retrofit/retrofit.dart';

part 'church_api.g.dart';

/// Igrejas (`ChurchResource`), no Dio principal. Qualquer usuário autenticado.
@RestApi()
abstract class ChurchApi {
  factory ChurchApi(Dio dio) = _ChurchApi;

  /// Sede primeiro, depois as filiais em ordem alfabética.
  @GET('/v1/churches')
  Future<List<ChurchSummaryApiModel>> list();

  /// Cadastro de Igrejas (só Administrador): todas, com os dados completos.
  @GET('/v1/churches/manage')
  Future<List<ChurchDetailsApiModel>> manage();

  /// Sem `id` cadastra (filial da sede); com `id` altera. Erros por campo: 400 `{"fields": {...}}`.
  @POST('/v1/churches')
  Future<ChurchDetailsApiModel> save(@Body() ChurchInputRequest request);

  @PUT('/v1/churches/{id}/active')
  Future<ChurchDetailsApiModel> setActive(@Path('id') int id, @Body() ChurchActiveRequest request);
}
