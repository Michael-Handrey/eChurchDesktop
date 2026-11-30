import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'report_api_model.g.dart';

/// Corpo de `POST /api/v1/reports/ministries` (MinistriesReportDTO). Nulos = todas as igrejas / todos os ministérios.
@JsonSerializable()
class const MinistriesReportRequest({final int? churchId, final int? ministryId}) extends Equatable {
  factory MinistriesReportRequest.fromJson(Map<String, dynamic> json) => _$MinistriesReportRequestFromJson(json);

  Map<String, dynamic> toJson() => _$MinistriesReportRequestToJson(this);

  @override
  List<Object?> get props => [churchId, ministryId];
}
