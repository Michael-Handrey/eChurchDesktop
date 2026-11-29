import 'package:dio/dio.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/system/system_repository.dart';
import 'package:echurch_desktop/data/services/api/mappers/dio_exception_mapper.dart';
import 'package:echurch_desktop/data/services/api/model/system/system_api_model.dart';
import 'package:echurch_desktop/data/services/api/system_api.dart';
import 'package:echurch_desktop/domain/models/system/system_info.dart';

class SystemRepositoryRemote({required final SystemApi _api}) implements SystemRepository {
  @override
  Future<Result<SystemRules>> rules() async {
    try {
      return Result.ok((await _api.rules()).toDomain());
    } on DioException catch (e, st) {
      return Result.error(e.toAppException(st));
    }
  }

  @override
  Future<Result<SystemRules>> saveRules(SystemRules rules) async {
    try {
      final saved = await _api.saveRules(SystemRulesRequest(childMaxAge: rules.childMaxAge, memberMinAge: rules.memberMinAge, adultAge: rules.adultAge));
      return Result.ok(saved.toDomain());
    } on DioException catch (e, st) {
      // 400 {"fields": {...}}: idades incoerentes (mensagem de cada campo).
      return Result.error(e.toAppException(st));
    }
  }
}

extension on SystemRulesApiModel {
  SystemRules toDomain() => SystemRules(
    childMaxAge: childMaxAge ?? SystemRules.defaults.childMaxAge,
    memberMinAge: memberMinAge ?? SystemRules.defaults.memberMinAge,
    adultAge: adultAge ?? SystemRules.defaults.adultAge,
    updatedAt: DateTime.tryParse(updatedAt ?? ''),
    updatedBy: updatedBy?.trim(),
  );
}
