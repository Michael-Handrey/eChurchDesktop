import 'package:echurch_desktop/data/services/api/model/member/member_form_api_model.dart';
import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'church_api_model.g.dart';

/// Membro num cargo da diretoria (OfficerDTO).
@JsonSerializable()
class const ChurchOfficerApiModel({required final int id, final String? name}) extends Equatable {
  factory ChurchOfficerApiModel.fromJson(Map<String, dynamic> json) => _$ChurchOfficerApiModelFromJson(json);

  Map<String, dynamic> toJson() => _$ChurchOfficerApiModelToJson(this);

  @override
  List<Object?> get props => [id, name];
}

/// Item de `GET /api/v1/churches/manage` (ChurchDetailsDTO, só Administrador). Datas "aaaa-mm-dd".
@JsonSerializable(explicitToJson: true)
class const ChurchDetailsApiModel({
  required final int id,
  final String? name,
  final bool? headquarters,
  final bool? active,
  final String? tradeName,
  final String? legalName,
  final String? cnpj,
  final String? openingDate,
  final String? permitStartDate,
  final String? permitEndDate,
  final MemberEditAddressApiModel? address,
  final MemberContactInput? contact,
  final ChurchOfficerApiModel? president,
  final ChurchOfficerApiModel? vicePresident,
  final ChurchOfficerApiModel? firstTreasurer,
  final ChurchOfficerApiModel? secondTreasurer,
  final ChurchOfficerApiModel? firstSecretary,
  final ChurchOfficerApiModel? secondSecretary,
  final int? memberCount,
  final int? activeUserCount,
}) extends Equatable {
  factory ChurchDetailsApiModel.fromJson(Map<String, dynamic> json) => _$ChurchDetailsApiModelFromJson(json);

  Map<String, dynamic> toJson() => _$ChurchDetailsApiModelToJson(this);

  @override
  List<Object?> get props => [
    id,
    name,
    headquarters,
    active,
    tradeName,
    legalName,
    cnpj,
    openingDate,
    permitStartDate,
    permitEndDate,
    address,
    contact,
    president,
    vicePresident,
    firstTreasurer,
    secondTreasurer,
    firstSecretary,
    secondSecretary,
    memberCount,
    activeUserCount,
  ];
}

/// Corpo de `POST /api/v1/churches` (ChurchInputDTO): sem [id] cadastra (filial da sede), com [id] altera.
@JsonSerializable(includeIfNull: false, explicitToJson: true)
class const ChurchInputRequest({
  final int? id,
  final String? tradeName,
  final String? legalName,
  final String? cnpj,
  final String? openingDate,
  final String? permitStartDate,
  final String? permitEndDate,
  final MemberAddressInput? address,
  final MemberContactInput? contact,
  final int? presidentId,
  final int? vicePresidentId,
  final int? firstTreasurerId,
  final int? secondTreasurerId,
  final int? firstSecretaryId,
  final int? secondSecretaryId,
}) extends Equatable {
  factory ChurchInputRequest.fromJson(Map<String, dynamic> json) => _$ChurchInputRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ChurchInputRequestToJson(this);

  @override
  List<Object?> get props => [
    id,
    tradeName,
    legalName,
    cnpj,
    openingDate,
    permitStartDate,
    permitEndDate,
    address,
    contact,
    presidentId,
    vicePresidentId,
    firstTreasurerId,
    secondTreasurerId,
    firstSecretaryId,
    secondSecretaryId,
  ];
}

/// Corpo de `PUT /api/v1/churches/{id}/active` (ChurchActiveDTO).
@JsonSerializable()
class const ChurchActiveRequest({required final bool active}) extends Equatable {
  factory ChurchActiveRequest.fromJson(Map<String, dynamic> json) => _$ChurchActiveRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ChurchActiveRequestToJson(this);

  @override
  List<Object?> get props => [active];
}
