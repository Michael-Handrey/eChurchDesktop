// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_create_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserCreateRequest _$UserCreateRequestFromJson(Map<String, dynamic> json) => UserCreateRequest(
  login: json['login'] as String,
  name: json['name'] as String,
  churchId: (json['churchId'] as num).toInt(),
  groupIds: (json['groupIds'] as List<dynamic>).map((e) => (e as num).toInt()).toList(),
  personId: (json['personId'] as num?)?.toInt(),
  temporaryPassword: json['temporaryPassword'] as String?,
);

Map<String, dynamic> _$UserCreateRequestToJson(UserCreateRequest instance) => <String, dynamic>{
  'login': instance.login,
  'name': instance.name,
  'churchId': instance.churchId,
  'groupIds': instance.groupIds,
  'personId': ?instance.personId,
  'temporaryPassword': ?instance.temporaryPassword,
};

UserCreatedApiModel _$UserCreatedApiModelFromJson(Map<String, dynamic> json) => UserCreatedApiModel(
  user: UserSummaryApiModel.fromJson(json['user'] as Map<String, dynamic>),
  temporaryPassword: json['temporaryPassword'] as String,
);

Map<String, dynamic> _$UserCreatedApiModelToJson(
  UserCreatedApiModel instance,
) => <String, dynamic>{
  'user': instance.user.toJson(),
  'temporaryPassword': instance.temporaryPassword,
};
