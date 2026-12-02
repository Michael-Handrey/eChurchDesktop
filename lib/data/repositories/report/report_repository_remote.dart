import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/report/report_repository.dart';
import 'package:echurch_desktop/data/services/api/mappers/dio_exception_mapper.dart';
import 'package:echurch_desktop/data/services/api/model/report/report_api_model.dart';
import 'package:echurch_desktop/data/services/api/report_api.dart';
import 'package:echurch_desktop/domain/models/report/member_document.dart';

class ReportRepositoryRemote({required final ReportApi _api}) implements ReportRepository {
  @override
  Future<Result<Uint8List>> ministries({int? churchId, int? ministryId}) => _pdf(() => _api.ministries(MinistriesReportRequest(churchId: churchId, ministryId: ministryId)));

  @override
  Future<Result<Uint8List>> children({int? churchId, required int minAge, required int maxAge, DateTime? referenceDate}) => _pdf(
    () => _api.children(ChildrenReportRequest(churchId: churchId, minAge: minAge, maxAge: maxAge, referenceDate: referenceDate == null ? null : isoDate(referenceDate))),
  );

  @override
  Future<Result<Uint8List>> birthdays({int? churchId, required int month, required int year}) => _pdf(() => _api.birthdays(BirthdaysReportRequest(churchId: churchId, month: month, year: year)));

  @override
  Future<Result<Uint8List>> members({int? churchId, int? roleId, bool withoutRole = false, bool includeInactive = false, bool onlyInactive = false, bool byRole = false}) => _pdf(
    () => _api.members(
      MembersReportRequest(
        churchId: churchId,
        roleId: withoutRole ? null : roleId,
        withoutRole: withoutRole ? true : null,
        includeInactive: includeInactive ? true : null,
        onlyInactive: onlyInactive ? true : null,
        order: byRole ? 'ROLE' : 'NAME',
      ),
    ),
  );

  @override
  Future<Result<Uint8List>> churchSummary({int? churchId}) => _pdf(() => _api.churchSummary(ChurchSummaryRequest(churchId: churchId)));

  @override
  Future<Result<Uint8List>> memberRecord(int personId) => _pdf(() => _api.memberRecord(MemberRecordRequest(personId: personId)));

  @override
  Future<Result<Uint8List>> memberDocument(int personId, MemberDocumentType type, {String? destinationChurch, String? destinationCity}) => _pdf(
    () => _api.memberDocument(
      MemberDocumentRequest(
        personId: personId,
        type: type.apiValue,
        destinationChurch: _blankToNull(destinationChurch),
        destinationCity: _blankToNull(destinationCity),
      ),
    ),
  );

  static String? _blankToNull(String? value) => value == null || value.trim().isEmpty ? null : value.trim();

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
