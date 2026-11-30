// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'credential_api_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CredentialRowApiModel _$CredentialRowApiModelFromJson(
  Map<String, dynamic> json,
) => CredentialRowApiModel(
  id: (json['id'] as num).toInt(),
  name: json['name'] as String?,
  churchId: (json['churchId'] as num?)?.toInt(),
  churchName: json['churchName'] as String?,
  roleName: json['roleName'] as String?,
  printed: json['printed'] as bool?,
  problems: (json['problems'] as List<dynamic>?)?.map((e) => e as String).toList(),
);

Map<String, dynamic> _$CredentialRowApiModelToJson(
  CredentialRowApiModel instance,
) => <String, dynamic>{
  'id': instance.id,
  'name': instance.name,
  'churchId': instance.churchId,
  'churchName': instance.churchName,
  'roleName': instance.roleName,
  'printed': instance.printed,
  'problems': instance.problems,
};

CredentialPrintRequest _$CredentialPrintRequestFromJson(
  Map<String, dynamic> json,
) => CredentialPrintRequest(
  memberIds: (json['memberIds'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
);

Map<String, dynamic> _$CredentialPrintRequestToJson(
  CredentialPrintRequest instance,
) => <String, dynamic>{'memberIds': instance.memberIds};
