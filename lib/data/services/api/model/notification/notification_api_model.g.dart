// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_api_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

NotificationApiModel _$NotificationApiModelFromJson(
  Map<String, dynamic> json,
) => NotificationApiModel(
  key: json['key'] as String,
  type: json['type'] as String?,
  title: json['title'] as String?,
  message: json['message'] as String?,
  date: json['date'] as String?,
  churchId: (json['churchId'] as num?)?.toInt(),
  churchName: json['churchName'] as String?,
  target: json['target'] as String?,
  targetId: (json['targetId'] as num?)?.toInt(),
  dismissable: json['dismissable'] as bool?,
);

Map<String, dynamic> _$NotificationDismissInputToJson(
  NotificationDismissInput instance,
) => <String, dynamic>{
  'stringify': instance.stringify,
  'key': instance.key,
  'props': instance.props,
};
