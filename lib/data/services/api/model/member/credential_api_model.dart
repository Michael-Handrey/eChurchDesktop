import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'credential_api_model.g.dart';

/// Item de `GET /api/v1/credentials` (CredentialRowDTO).
@JsonSerializable()
class const CredentialRowApiModel({
  required final int id,
  final String? name,
  final int? churchId,
  final String? churchName,
  final String? roleName,
  final bool? printed,
  final List<String>? problems,
}) extends Equatable {
  factory CredentialRowApiModel.fromJson(Map<String, dynamic> json) => _$CredentialRowApiModelFromJson(json);

  Map<String, dynamic> toJson() => _$CredentialRowApiModelToJson(this);

  @override
  List<Object?> get props => [id, name, churchId, churchName, roleName, printed, problems];
}

/// Corpo de `POST /api/v1/credentials/print` (CredentialPrintDTO).
@JsonSerializable()
class const CredentialPrintRequest({required final List<int> memberIds}) extends Equatable {
  factory CredentialPrintRequest.fromJson(Map<String, dynamic> json) => _$CredentialPrintRequestFromJson(json);

  Map<String, dynamic> toJson() => _$CredentialPrintRequestToJson(this);

  @override
  List<Object?> get props => [memberIds];
}
