import 'package:echurch_desktop/data/services/api/model/user/user_summary_api_model.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'user_create_request.g.dart';

/// Corpo de `POST /api/v1/users` (UserCreateRequestDTO): `personId` e `temporaryPassword` opcionais
/// (sem senha, o backend gera uma).
@JsonSerializable(includeIfNull: false)
class const UserCreateRequest({
  required final String login,
  required final String name,
  required final int churchId,
  required final List<int> groupIds,
  final int? personId,
  final String? temporaryPassword,
}) extends Equatable {
  factory UserCreateRequest.fromJson(Map<String, dynamic> json) => _$UserCreateRequestFromJson(json);

  Map<String, dynamic> toJson() => _$UserCreateRequestToJson(this);

  @override
  List<Object?> get props => [login, name, churchId, groupIds, personId, temporaryPassword];

  @override
  bool? get stringify => false;
}

/// Resposta do cadastro (UserCreatedDTO): o usuário e a senha provisória, que só vem aqui.
@JsonSerializable()
class const UserCreatedApiModel({required final UserSummaryApiModel user, required final String temporaryPassword}) extends Equatable {
  factory UserCreatedApiModel.fromJson(Map<String, dynamic> json) => _$UserCreatedApiModelFromJson(json);

  Map<String, dynamic> toJson() => _$UserCreatedApiModelToJson(this);

  @override
  List<Object?> get props => [user, temporaryPassword];

  @override
  bool? get stringify => false;
}
