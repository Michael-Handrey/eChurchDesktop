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

/// Corpo de `POST /api/v1/reports/children` (ChildrenReportDTO). Nulos = todas as igrejas / faixa padrão (0 até a
/// idade adulta menos 1) / idade de hoje. [referenceDate] em `yyyy-MM-dd`.
@JsonSerializable()
class const ChildrenReportRequest({final int? churchId, final int? minAge, final int? maxAge, final String? referenceDate}) extends Equatable {
  factory ChildrenReportRequest.fromJson(Map<String, dynamic> json) => _$ChildrenReportRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ChildrenReportRequestToJson(this);

  @override
  List<Object?> get props => [churchId, minAge, maxAge, referenceDate];
}

/// Corpo de `POST /api/v1/reports/birthdays` (BirthdaysReportDTO). [churchId] nulo = todas; [month] de 1 a 12; [year] = o
/// ano da idade que completam.
@JsonSerializable()
class const BirthdaysReportRequest({final int? churchId, required final int month, required final int year}) extends Equatable {
  factory BirthdaysReportRequest.fromJson(Map<String, dynamic> json) => _$BirthdaysReportRequestFromJson(json);

  Map<String, dynamic> toJson() => _$BirthdaysReportRequestToJson(this);

  @override
  List<Object?> get props => [churchId, month, year];
}
