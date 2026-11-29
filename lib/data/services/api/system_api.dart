import 'package:dio/dio.dart';
import 'package:echurch_desktop/data/services/api/model/system/system_api_model.dart';
import 'package:retrofit/retrofit.dart';

part 'system_api.g.dart';

/// Configurações > Geral (`SystemResource`): regras do sistema (ler qualquer autenticado, alterar só o
/// Administrador).
@RestApi()
abstract class SystemApi {
  factory SystemApi(Dio dio) = _SystemApi;

  @GET('/v1/system/rules')
  Future<SystemRulesApiModel> rules();

  /// Erros por campo: 400 `{"fields": {"adultAge": "..."}}`.
  @PUT('/v1/system/rules')
  Future<SystemRulesApiModel> saveRules(@Body() SystemRulesRequest request);
}
