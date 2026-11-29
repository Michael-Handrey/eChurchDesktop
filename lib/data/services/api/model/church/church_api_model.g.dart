// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'church_api_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ChurchOfficerApiModel _$ChurchOfficerApiModelFromJson(
  Map<String, dynamic> json,
) => ChurchOfficerApiModel(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String?,
);

Map<String, dynamic> _$ChurchOfficerApiModelToJson(
  ChurchOfficerApiModel instance,
) => <String, dynamic>{'id': instance.id, 'name': instance.name};

ChurchDetailsApiModel _$ChurchDetailsApiModelFromJson(
  Map<String, dynamic> json,
) => ChurchDetailsApiModel(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String?,
  headquarters: json['headquarters'] as bool?,
  active: json['active'] as bool?,
  tradeName: json['tradeName'] as String?,
  legalName: json['legalName'] as String?,
  cnpj: json['cnpj'] as String?,
  openingDate: json['openingDate'] as String?,
  permitStartDate: json['permitStartDate'] as String?,
  permitEndDate: json['permitEndDate'] as String?,
  address: json['address'] == null
      ? null
      : MemberEditAddressApiModel.fromJson(
          json['address'] as Map<String, dynamic>,
        ),
  contact: json['contact'] == null ? null : MemberContactInput.fromJson(json['contact'] as Map<String, dynamic>),
  president: json['president'] == null
      ? null
      : ChurchOfficerApiModel.fromJson(
          json['president'] as Map<String, dynamic>,
        ),
  vicePresident: json['vicePresident'] == null
      ? null
      : ChurchOfficerApiModel.fromJson(
          json['vicePresident'] as Map<String, dynamic>,
        ),
  firstTreasurer: json['firstTreasurer'] == null
      ? null
      : ChurchOfficerApiModel.fromJson(
          json['firstTreasurer'] as Map<String, dynamic>,
        ),
  secondTreasurer: json['secondTreasurer'] == null
      ? null
      : ChurchOfficerApiModel.fromJson(
          json['secondTreasurer'] as Map<String, dynamic>,
        ),
  firstSecretary: json['firstSecretary'] == null
      ? null
      : ChurchOfficerApiModel.fromJson(
          json['firstSecretary'] as Map<String, dynamic>,
        ),
  secondSecretary: json['secondSecretary'] == null
      ? null
      : ChurchOfficerApiModel.fromJson(
          json['secondSecretary'] as Map<String, dynamic>,
        ),
  memberCount: (json['memberCount'] as num?)?.toInt(),
  activeUserCount: (json['activeUserCount'] as num?)?.toInt(),
);

Map<String, dynamic> _$ChurchDetailsApiModelToJson(
  ChurchDetailsApiModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'headquarters': instance.headquarters,
  'active': instance.active,
  'tradeName': instance.tradeName,
  'legalName': instance.legalName,
  'cnpj': instance.cnpj,
  'openingDate': instance.openingDate,
  'permitStartDate': instance.permitStartDate,
  'permitEndDate': instance.permitEndDate,
  'address': instance.address?.toJson(),
  'contact': instance.contact?.toJson(),
  'president': instance.president?.toJson(),
  'vicePresident': instance.vicePresident?.toJson(),
  'firstTreasurer': instance.firstTreasurer?.toJson(),
  'secondTreasurer': instance.secondTreasurer?.toJson(),
  'firstSecretary': instance.firstSecretary?.toJson(),
  'secondSecretary': instance.secondSecretary?.toJson(),
  'memberCount': instance.memberCount,
  'activeUserCount': instance.activeUserCount,
};

ChurchInputRequest _$ChurchInputRequestFromJson(
  Map<String, dynamic> json,
) => ChurchInputRequest(
  id: (json['id'] as num?)?.toInt(),
  tradeName: json['tradeName'] as String?,
  legalName: json['legalName'] as String?,
  cnpj: json['cnpj'] as String?,
  openingDate: json['openingDate'] as String?,
  permitStartDate: json['permitStartDate'] as String?,
  permitEndDate: json['permitEndDate'] as String?,
  address: json['address'] == null ? null : MemberAddressInput.fromJson(json['address'] as Map<String, dynamic>),
  contact: json['contact'] == null ? null : MemberContactInput.fromJson(json['contact'] as Map<String, dynamic>),
  presidentId: (json['presidentId'] as num?)?.toInt(),
  vicePresidentId: (json['vicePresidentId'] as num?)?.toInt(),
  firstTreasurerId: (json['firstTreasurerId'] as num?)?.toInt(),
  secondTreasurerId: (json['secondTreasurerId'] as num?)?.toInt(),
  firstSecretaryId: (json['firstSecretaryId'] as num?)?.toInt(),
  secondSecretaryId: (json['secondSecretaryId'] as num?)?.toInt(),
);

Map<String, dynamic> _$ChurchInputRequestToJson(ChurchInputRequest instance) => <String, dynamic>{
  'id': ?instance.id,
  'tradeName': ?instance.tradeName,
  'legalName': ?instance.legalName,
  'cnpj': ?instance.cnpj,
  'openingDate': ?instance.openingDate,
  'permitStartDate': ?instance.permitStartDate,
  'permitEndDate': ?instance.permitEndDate,
  'address': ?instance.address?.toJson(),
  'contact': ?instance.contact?.toJson(),
  'presidentId': ?instance.presidentId,
  'vicePresidentId': ?instance.vicePresidentId,
  'firstTreasurerId': ?instance.firstTreasurerId,
  'secondTreasurerId': ?instance.secondTreasurerId,
  'firstSecretaryId': ?instance.firstSecretaryId,
  'secondSecretaryId': ?instance.secondSecretaryId,
};

ChurchActiveRequest _$ChurchActiveRequestFromJson(Map<String, dynamic> json) => ChurchActiveRequest(active: json['active'] as bool);

Map<String, dynamic> _$ChurchActiveRequestToJson(
  ChurchActiveRequest instance,
) => <String, dynamic>{'active': instance.active};
