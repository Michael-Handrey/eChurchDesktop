import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/credential/credential_repository.dart';
import 'package:echurch_desktop/data/services/api/credential_api.dart';
import 'package:echurch_desktop/data/services/api/mappers/dio_exception_mapper.dart';
import 'package:echurch_desktop/data/services/api/model/member/credential_api_model.dart';
import 'package:echurch_desktop/domain/models/member/credential.dart';

class CredentialRepositoryRemote({required final CredentialApi _api}) implements CredentialRepository {
  @override
  Future<Result<List<CredentialRow>>> list({int? churchId, bool onlyPending = false}) async {
    try {
      final rows = await _api.list(churchId: churchId, onlyPending: onlyPending ? true : null);
      return Result.ok([
        for (final row in rows)
          CredentialRow(
            id: row.id,
            name: (row.name ?? '').trim(),
            churchId: row.churchId,
            churchName: (row.churchName ?? '').trim(),
            roleName: (row.roleName ?? '').trim().isEmpty ? 'MEMBRO' : row.roleName!.trim(),
            printed: row.printed ?? false,
            problems: row.problems ?? const [],
          ),
      ]);
    } on DioException catch (e, st) {
      return Result.error(e.toAppException(st));
    }
  }

  @override
  Future<Result<Uint8List>> print(List<int> memberIds) async {
    try {
      return Result.ok(Uint8List.fromList(await _api.print(CredentialPrintRequest(memberIds: memberIds))));
    } on DioException catch (e, st) {
      // A resposta foi pedida em bytes: o erro (JSON com a mensagem) também vem em bytes.
      return Result.error(_withJsonBody(e).toAppException(st));
    }
  }

  static DioException _withJsonBody(DioException e) {
    final response = e.response;
    if (response == null || response.data is! List<int>) return e;
    try {
      final body = jsonDecode(utf8.decode(response.data as List<int>));
      return e.copyWith(
        response: Response(requestOptions: response.requestOptions, statusCode: response.statusCode, headers: response.headers, data: body),
      );
    } on FormatException {
      return e;
    }
  }
}
