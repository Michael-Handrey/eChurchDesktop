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
