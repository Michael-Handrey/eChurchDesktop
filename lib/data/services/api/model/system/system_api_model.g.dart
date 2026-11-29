// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'system_api_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

SystemRulesApiModel _$SystemRulesApiModelFromJson(Map<String, dynamic> json) => SystemRulesApiModel(
  childMaxAge: (json['childMaxAge'] as num?)?.toInt(),
  memberMinAge: (json['memberMinAge'] as num?)?.toInt(),
  adultAge: (json['adultAge'] as num?)?.toInt(),
  childrenMaxAge: (json['childrenMaxAge'] as num?)?.toInt(),
  updatedAt: json['updatedAt'] as String?,
  updatedBy: json['updatedBy'] as String?,
);

Map<String, dynamic> _$SystemRulesApiModelToJson(
  SystemRulesApiModel instance,
) => <String, dynamic>{
  'childMaxAge': instance.childMaxAge,
  'memberMinAge': instance.memberMinAge,
  'adultAge': instance.adultAge,
  'childrenMaxAge': instance.childrenMaxAge,
  'updatedAt': instance.updatedAt,
  'updatedBy': instance.updatedBy,
};

SystemRulesRequest _$SystemRulesRequestFromJson(Map<String, dynamic> json) => SystemRulesRequest(
  childMaxAge: (json['childMaxAge'] as num).toInt(),
  memberMinAge: (json['memberMinAge'] as num).toInt(),
  adultAge: (json['adultAge'] as num).toInt(),
);

Map<String, dynamic> _$SystemRulesRequestToJson(SystemRulesRequest instance) => <String, dynamic>{
  'childMaxAge': instance.childMaxAge,
  'memberMinAge': instance.memberMinAge,
  'adultAge': instance.adultAge,
};
