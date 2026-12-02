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

BirthdaysReportRequest _$BirthdaysReportRequestFromJson(
  Map<String, dynamic> json,
) => BirthdaysReportRequest(
  churchId: (json['churchId'] as num?)?.toInt(),
  month: (json['month'] as num).toInt(),
  year: (json['year'] as num).toInt(),
);

Map<String, dynamic> _$BirthdaysReportRequestToJson(
  BirthdaysReportRequest instance,
) => <String, dynamic>{
  'churchId': instance.churchId,
  'month': instance.month,
  'year': instance.year,
};

MembersReportRequest _$MembersReportRequestFromJson(
  Map<String, dynamic> json,
) => MembersReportRequest(
  churchId: (json['churchId'] as num?)?.toInt(),
  roleId: (json['roleId'] as num?)?.toInt(),
  withoutRole: json['withoutRole'] as bool?,
  includeInactive: json['includeInactive'] as bool?,
  onlyInactive: json['onlyInactive'] as bool?,
  order: json['order'] as String?,
);

Map<String, dynamic> _$MembersReportRequestToJson(
  MembersReportRequest instance,
) => <String, dynamic>{
  'churchId': instance.churchId,
  'roleId': instance.roleId,
  'withoutRole': instance.withoutRole,
  'includeInactive': instance.includeInactive,
  'onlyInactive': instance.onlyInactive,
  'order': instance.order,
};

MemberRecordRequest _$MemberRecordRequestFromJson(Map<String, dynamic> json) => MemberRecordRequest(personId: (json['personId'] as num).toInt());

Map<String, dynamic> _$MemberRecordRequestToJson(
  MemberRecordRequest instance,
) => <String, dynamic>{'personId': instance.personId};

MemberDocumentRequest _$MemberDocumentRequestFromJson(
  Map<String, dynamic> json,
) => MemberDocumentRequest(
  personId: (json['personId'] as num).toInt(),
  type: json['type'] as String,
  destinationChurch: json['destinationChurch'] as String?,
  destinationCity: json['destinationCity'] as String?,
);

Map<String, dynamic> _$MemberDocumentRequestToJson(
  MemberDocumentRequest instance,
) => <String, dynamic>{
  'personId': instance.personId,
  'type': instance.type,
  'destinationChurch': instance.destinationChurch,
  'destinationCity': instance.destinationCity,
};

ChurchSummaryRequest _$ChurchSummaryRequestFromJson(
  Map<String, dynamic> json,
) => ChurchSummaryRequest(churchId: (json['churchId'] as num?)?.toInt());

Map<String, dynamic> _$ChurchSummaryRequestToJson(
  ChurchSummaryRequest instance,
) => <String, dynamic>{'churchId': instance.churchId};
