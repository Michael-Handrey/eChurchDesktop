import 'package:dio/dio.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/church/church_admin_repository.dart';
import 'package:echurch_desktop/data/services/api/church_api.dart';
import 'package:echurch_desktop/data/services/api/mappers/church_api_model_mapper.dart';
import 'package:echurch_desktop/data/services/api/mappers/dio_exception_mapper.dart';
import 'package:echurch_desktop/data/services/api/model/church/church_api_model.dart';
import 'package:echurch_desktop/domain/models/church/church_details.dart';

class ChurchAdminRepositoryRemote({required final ChurchApi _churchApi}) implements ChurchAdminRepository {
  @override
  Future<Result<List<ChurchDetails>>> list() async {
    try {
      final churches = await _churchApi.manage();
      return Result.ok([for (final church in churches) church.toDomain()]);
    } on DioException catch (e, st) {
      return Result.error(e.toAppException(st));
    }
  }

  @override
  Future<Result<ChurchDetails>> save(ChurchDraft draft) async {
    try {
      return Result.ok((await _churchApi.save(draft.toRequest())).toDomain());
    } on DioException catch (e, st) {
      // 400 {"fields": {...}}: o erro de cada campo (o formulário mostra no lugar certo).
      return Result.error(e.toAppException(st));
    }
  }

  @override
  Future<Result<ChurchDetails>> setActive(int churchId, {required bool active}) async {
    try {
      return Result.ok((await _churchApi.setActive(churchId, ChurchActiveRequest(active: active))).toDomain());
    } on DioException catch (e, st) {
      // 400: a sede, ou igreja com usuários ativos (mensagem da API).
      return Result.error(e.toAppException(st));
    }
  }
}
