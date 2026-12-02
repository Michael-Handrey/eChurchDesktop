import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';

part 'event_api_model.g.dart';

/// Item de `GET /api/v1/events` (EventDTO). Datas em `yyyy-MM-dd`; horários em `HH:mm`.
@JsonSerializable()
class const EventApiModel({
  required final int id,
  final int? churchId,
  final String? churchName,
  final String? name,
  final String? type,
  final String? description,
  final String? instagramUrl,
  final String? facebookUrl,
  final String? startDate,
  final String? startTime,
  final String? endTime,
  final String? recurrence,
  final int? repeatInterval,
  final List<int>? weekDays,
  final String? monthMode,
  final int? monthDay,
  final int? monthWeek,
  final int? monthWeekday,
  final String? untilDate,
  final int? occurrenceCount,
  final int? priority,
  final bool? active,
  final String? schedule,
  final String? nextDate,
}) extends Equatable {
  factory EventApiModel.fromJson(Map<String, dynamic> json) => _$EventApiModelFromJson(json);

  Map<String, dynamic> toJson() => _$EventApiModelToJson(this);

  @override
  List<Object?> get props => [
    id, churchId, churchName, name, type, description, instagramUrl, facebookUrl, startDate, startTime, endTime, recurrence, repeatInterval, weekDays, //
    monthMode, monthDay, monthWeek, monthWeekday, untilDate, occurrenceCount, priority, active, schedule, nextDate,
  ];
}

/// Item de `GET /api/v1/events/agenda` (OccurrenceDTO).
@JsonSerializable()
class const OccurrenceApiModel({
  required final int eventId,
  final String? date,
  final String? startTime,
  final String? endTime,
  final String? name,
  final String? description,
  final String? type,
  final int? priority,
  final int? churchId,
  final String? churchName,
  final String? recurrence,
  final bool? highlighted,
  final List<String>? together,
}) extends Equatable {
  factory OccurrenceApiModel.fromJson(Map<String, dynamic> json) => _$OccurrenceApiModelFromJson(json);

  Map<String, dynamic> toJson() => _$OccurrenceApiModelToJson(this);

  @override
  List<Object?> get props => [eventId, date, startTime, endTime, name, description, type, priority, churchId, churchName, recurrence, highlighted, together];
}

/// Corpo de `POST/PUT /api/v1/events` e de `POST /api/v1/events/conflicts` (EventInputDTO).
@JsonSerializable(includeIfNull: false)
class const EventInput({
  final int? churchId,
  final String? name,
  final String? type,
  final String? description,
  final String? instagramUrl,
  final String? facebookUrl,
  final String? startDate,
  final String? startTime,
  final String? endTime,
  final String? recurrence,
  final int? repeatInterval,
  final List<int>? weekDays,
  final String? monthMode,
  final int? monthDay,
  final int? monthWeek,
  final int? monthWeekday,
  final String? untilDate,
  final int? occurrenceCount,
  final int? priority,
}) extends Equatable {
  factory EventInput.fromJson(Map<String, dynamic> json) => _$EventInputFromJson(json);

  Map<String, dynamic> toJson() => _$EventInputToJson(this);

  @override
  List<Object?> get props => [
    churchId, name, type, description, instagramUrl, facebookUrl, startDate, startTime, endTime, recurrence, repeatInterval, weekDays, monthMode, //
    monthDay, monthWeek, monthWeekday, untilDate, occurrenceCount, priority,
  ];
}

/// Corpo de `PUT /api/v1/events/{id}/active`.
@JsonSerializable()
class const EventActiveInput({required final bool active}) extends Equatable {
  factory EventActiveInput.fromJson(Map<String, dynamic> json) => _$EventActiveInputFromJson(json);

  Map<String, dynamic> toJson() => _$EventActiveInputToJson(this);

  @override
  List<Object?> get props => [active];
}

/// Um encontro (ConflictDTO).
@JsonSerializable()
class const ConflictApiModel({final String? date, final String? startTime, required final int eventId, final String? name, final int? priority}) extends Equatable {
  factory ConflictApiModel.fromJson(Map<String, dynamic> json) => _$ConflictApiModelFromJson(json);

  Map<String, dynamic> toJson() => _$ConflictApiModelToJson(this);

  @override
  List<Object?> get props => [date, startTime, eventId, name, priority];
}

/// Resposta de `POST /api/v1/events/conflicts` (ConflictsDTO).
@JsonSerializable()
class const ConflictsApiModel({final int? total, final List<ConflictApiModel>? items}) extends Equatable {
  factory ConflictsApiModel.fromJson(Map<String, dynamic> json) => _$ConflictsApiModelFromJson(json);

  Map<String, dynamic> toJson() => _$ConflictsApiModelToJson(this);

  @override
  List<Object?> get props => [total, items];
}
