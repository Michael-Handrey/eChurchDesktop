import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/report/report_repository.dart';
import 'package:echurch_desktop/data/services/api/mappers/dio_exception_mapper.dart';
import 'package:echurch_desktop/data/services/api/model/report/report_api_model.dart';
import 'package:echurch_desktop/data/services/api/report_api.dart';

class ReportRepositoryRemote({required final ReportApi _api}) implements ReportRepository {
  @override
  Future<Result<Uint8List>> ministries({int? churchId, int? ministryId}) => _pdf(() => _api.ministries(MinistriesReportRequest(churchId: churchId, ministryId: ministryId)));

  @override
  Future<Result<Uint8List>> children({int? churchId, required int minAge, required int maxAge, DateTime? referenceDate}) => _pdf(
    () => _api.children(ChildrenReportRequest(churchId: churchId, minAge: minAge, maxAge: maxAge, referenceDate: referenceDate == null ? null : isoDate(referenceDate))),
  );

  @override
  Future<Result<Uint8List>> birthdays({int? churchId, required int month, required int year}) => _pdf(() => _api.birthdays(BirthdaysReportRequest(churchId: churchId, month: month, year: year)));

  /// `yyyy-MM-dd` (LocalDate da API).
  static String isoDate(DateTime date) => '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<Result<Uint8List>> _pdf(Future<List<int>> Function() call) async {
    try {
      return Result.ok(Uint8List.fromList(await call()));
    } on DioException catch (e, st) {
      // A resposta foi pedida em bytes: o erro (JSON com a mensagem) também vem em bytes.
      return Result.error(e.withJsonBody().toAppException(st));
    }
  }
}
