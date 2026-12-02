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

/// Corpo de `POST /api/v1/reports/members` (MembersReportDTO). Nulos = todas as igrejas / todos os cargos;
/// [withoutRole] = só os sem cargo; [includeInactive] traz também os desativados; [onlyInactive] só os desativados;
/// [order] `NAME` (padrão) ou `ROLE`.
@JsonSerializable()
class const MembersReportRequest({
  final int? churchId,
  final int? roleId,
  final bool? withoutRole,
  final bool? includeInactive,
  final bool? onlyInactive,
  final String? order,
}) extends Equatable {
  factory MembersReportRequest.fromJson(Map<String, dynamic> json) => _$MembersReportRequestFromJson(json);

  Map<String, dynamic> toJson() => _$MembersReportRequestToJson(this);

  @override
  List<Object?> get props => [churchId, roleId, withoutRole, includeInactive, onlyInactive, order];
}

/// Corpo de `POST /api/v1/reports/member-record` (MemberRecordDTO): a ficha do membro.
@JsonSerializable()
class const MemberRecordRequest({required final int personId}) extends Equatable {
  factory MemberRecordRequest.fromJson(Map<String, dynamic> json) => _$MemberRecordRequestFromJson(json);

  Map<String, dynamic> toJson() => _$MemberRecordRequestToJson(this);

  @override
  List<Object?> get props => [personId];
}

/// Corpo de `POST /api/v1/reports/member-document` (MemberDocumentDTO). [type]: `DECLARATION`, `RECOMMENDATION` ou
/// `TRANSFER`; nas cartas, [destinationChurch] é obrigatória.
@JsonSerializable()
class const MemberDocumentRequest({
  required final int personId,
  required final String type,
  final String? destinationChurch,
  final String? destinationCity,
}) extends Equatable {
  factory MemberDocumentRequest.fromJson(Map<String, dynamic> json) => _$MemberDocumentRequestFromJson(json);

  Map<String, dynamic> toJson() => _$MemberDocumentRequestToJson(this);

  @override
  List<Object?> get props => [personId, type, destinationChurch, destinationCity];
}

/// Corpo de `POST /api/v1/reports/church-summary` (ChurchSummaryDTO): [churchId] nulo = todas (uma página cada e o total).
@JsonSerializable()
class const ChurchSummaryRequest({final int? churchId}) extends Equatable {
  factory ChurchSummaryRequest.fromJson(Map<String, dynamic> json) => _$ChurchSummaryRequestFromJson(json);

  Map<String, dynamic> toJson() => _$ChurchSummaryRequestToJson(this);

  @override
  List<Object?> get props => [churchId];
}
