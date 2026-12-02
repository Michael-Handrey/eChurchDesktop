import 'package:dio/dio.dart';
import 'package:echurch_desktop/data/services/api/model/report/report_api_model.dart';
import 'package:retrofit/retrofit.dart';

part 'report_api.g.dart';

/// Relatórios em PDF (`ReportResource`, só Secretaria/Administrador).
@RestApi()
abstract class ReportApi {
  factory ReportApi(Dio dio) = _ReportApi;

  /// Ministérios: o PDF (bytes). Erro 400 (ninguém para listar): JSON com a mensagem, também em bytes.
  @POST('/v1/reports/ministries')
  @DioResponseType(ResponseType.bytes)
  Future<List<int>> ministries(@Body() MinistriesReportRequest request);

  /// Crianças e Adolescentes: o PDF (bytes). Erro 400 (ninguém para listar): JSON com a mensagem, também em bytes.
  @POST('/v1/reports/children')
  @DioResponseType(ResponseType.bytes)
  Future<List<int>> children(@Body() ChildrenReportRequest request);

  /// Aniversariantes do mês: o PDF (bytes). Erro 400 (ninguém no mês): JSON com a mensagem, também em bytes.
  @POST('/v1/reports/birthdays')
  @DioResponseType(ResponseType.bytes)
  Future<List<int>> birthdays(@Body() BirthdaysReportRequest request);

  /// Membros por igreja e cargo: o PDF (bytes). Erro 400 (ninguém para listar): JSON com a mensagem, também em bytes.
  @POST('/v1/reports/members')
  @DioResponseType(ResponseType.bytes)
  Future<List<int>> members(@Body() MembersReportRequest request);

  /// Ficha do membro: o PDF (bytes). Erro 400/403: JSON com a mensagem, também em bytes.
  @POST('/v1/reports/member-record')
  @DioResponseType(ResponseType.bytes)
  Future<List<int>> memberRecord(@Body() MemberRecordRequest request);

  /// Declaração de membro ou carta: o PDF (bytes). Erro 400 (inativo, carta sem destino): JSON com a mensagem, em bytes.
  @POST('/v1/reports/member-document')
  @DioResponseType(ResponseType.bytes)
  Future<List<int>> memberDocument(@Body() MemberDocumentRequest request);

  /// Resumo da igreja (estatística): o PDF (bytes).
  @POST('/v1/reports/church-summary')
  @DioResponseType(ResponseType.bytes)
  Future<List<int>> churchSummary(@Body() ChurchSummaryRequest request);
}
