// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'report_api_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MinistriesReportRequest _$MinistriesReportRequestFromJson(
  Map<String, dynamic> json,
) => MinistriesReportRequest(
  churchId: (json['churchId'] as num?)?.toInt(),
  ministryId: (json['ministryId'] as num?)?.toInt(),
);

Map<String, dynamic> _$MinistriesReportRequestToJson(
  MinistriesReportRequest instance,
) => <String, dynamic>{
  'churchId': instance.churchId,
  'ministryId': instance.ministryId,
};

ChildrenReportRequest _$ChildrenReportRequestFromJson(
  Map<String, dynamic> json,
) => ChildrenReportRequest(
  churchId: (json['churchId'] as num?)?.toInt(),
  minAge: (json['minAge'] as num?)?.toInt(),
  maxAge: (json['maxAge'] as num?)?.toInt(),
  referenceDate: json['referenceDate'] as String?,
);

Map<String, dynamic> _$ChildrenReportRequestToJson(
  ChildrenReportRequest instance,
) => <String, dynamic>{
  'churchId': instance.churchId,
  'minAge': instance.minAge,
  'maxAge': instance.maxAge,
  'referenceDate': instance.referenceDate,
};
