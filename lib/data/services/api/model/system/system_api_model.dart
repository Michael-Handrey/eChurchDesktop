import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'system_api_model.g.dart';

/// `GET /api/v1/system/rules` (SystemRulesDTO). `updatedAt` "aaaa-mm-ddThh:mm:ss".
@JsonSerializable()
class const SystemRulesApiModel({
  final int? childMaxAge,
  final int? memberMinAge,
  final int? adultAge,
  final int? childrenMaxAge,
  final String? updatedAt,
  final String? updatedBy,
}) extends Equatable {
  factory SystemRulesApiModel.fromJson(Map<String, dynamic> json) => _$SystemRulesApiModelFromJson(json);

  Map<String, dynamic> toJson() => _$SystemRulesApiModelToJson(this);

  @override
  List<Object?> get props => [childMaxAge, memberMinAge, adultAge, childrenMaxAge, updatedAt, updatedBy];
}

/// Corpo de `PUT /api/v1/system/rules` (SystemRulesInputDTO).
@JsonSerializable()
class const SystemRulesRequest({required final int childMaxAge, required final int memberMinAge, required final int adultAge}) extends Equatable {
  factory SystemRulesRequest.fromJson(Map<String, dynamic> json) => _$SystemRulesRequestFromJson(json);

  Map<String, dynamic> toJson() => _$SystemRulesRequestToJson(this);

  @override
  List<Object?> get props => [childMaxAge, memberMinAge, adultAge];
}
