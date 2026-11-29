import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'user_profile_request.g.dart';

/// Corpo de `PUT /api/v1/users/{id}/profile` (UserProfileRequestDTO): o login e o nome do usuário.
@JsonSerializable()
class const UserProfileRequest({required final String login, required final String name}) extends Equatable {
  factory UserProfileRequest.fromJson(Map<String, dynamic> json) => _$UserProfileRequestFromJson(json);

  Map<String, dynamic> toJson() => _$UserProfileRequestToJson(this);

  @override
  List<Object?> get props => [login, name];
}
