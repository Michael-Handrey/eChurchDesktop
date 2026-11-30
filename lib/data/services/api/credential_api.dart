import 'package:dio/dio.dart';
import 'package:echurch_desktop/data/services/api/model/member/credential_api_model.dart';
import 'package:retrofit/retrofit.dart';

part 'credential_api.g.dart';

/// Carteirinhas de membro (`CredentialResource`, só Secretaria/Administrador).
@RestApi()
abstract class CredentialApi {
  factory CredentialApi(Dio dio) = _CredentialApi;

  @GET('/v1/credentials')
  Future<List<CredentialRowApiModel>> list({@Query('churchId') int? churchId, @Query('onlyPending') bool? onlyPending});

  /// O PDF (bytes). Erro 400: JSON com a mensagem (quem não pode ser impresso), também em bytes.
  @POST('/v1/credentials/print')
  @DioResponseType(ResponseType.bytes)
  Future<List<int>> print(@Body() CredentialPrintRequest request);
}
