// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'event_api_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

EventApiModel _$EventApiModelFromJson(Map<String, dynamic> json) => EventApiModel(
  id: (json['id'] as num).toInt(),
  churchId: (json['churchId'] as num?)?.toInt(),
  churchName: json['churchName'] as String?,
  name: json['name'] as String?,
  type: json['type'] as String?,
  description: json['description'] as String?,
  instagramUrl: json['instagramUrl'] as String?,
  facebookUrl: json['facebookUrl'] as String?,
  startDate: json['startDate'] as String?,
  startTime: json['startTime'] as String?,
  endTime: json['endTime'] as String?,
  recurrence: json['recurrence'] as String?,
  repeatInterval: (json['repeatInterval'] as num?)?.toInt(),
  weekDays: (json['weekDays'] as List<dynamic>?)?.map((e) => (e as num).toInt()).toList(),
  monthMode: json['monthMode'] as String?,
  monthDay: (json['monthDay'] as num?)?.toInt(),
  monthWeek: (json['monthWeek'] as num?)?.toInt(),
  monthWeekday: (json['monthWeekday'] as num?)?.toInt(),
  untilDate: json['untilDate'] as String?,
  occurrenceCount: (json['occurrenceCount'] as num?)?.toInt(),
  priority: (json['priority'] as num?)?.toInt(),
  active: json['active'] as bool?,
  schedule: json['schedule'] as String?,
  nextDate: json['nextDate'] as String?,
);

Map<String, dynamic> _$EventApiModelToJson(EventApiModel instance) => <String, dynamic>{
  'id': instance.id,
  'churchId': instance.churchId,
  'churchName': instance.churchName,
  'name': instance.name,
  'type': instance.type,
  'description': instance.description,
  'instagramUrl': instance.instagramUrl,
  'facebookUrl': instance.facebookUrl,
  'startDate': instance.startDate,
  'startTime': instance.startTime,
  'endTime': instance.endTime,
  'recurrence': instance.recurrence,
  'repeatInterval': instance.repeatInterval,
  'weekDays': instance.weekDays,
  'monthMode': instance.monthMode,
  'monthDay': instance.monthDay,
  'monthWeek': instance.monthWeek,
  'monthWeekday': instance.monthWeekday,
  'untilDate': instance.untilDate,
  'occurrenceCount': instance.occurrenceCount,
  'priority': instance.priority,
  'active': instance.active,
  'schedule': instance.schedule,
  'nextDate': instance.nextDate,
};

OccurrenceApiModel _$OccurrenceApiModelFromJson(Map<String, dynamic> json) => OccurrenceApiModel(
  eventId: (json['eventId'] as num).toInt(),
  date: json['date'] as String?,
  startTime: json['startTime'] as String?,
  endTime: json['endTime'] as String?,
  name: json['name'] as String?,
  description: json['description'] as String?,
  type: json['type'] as String?,
  priority: (json['priority'] as num?)?.toInt(),
  churchId: (json['churchId'] as num?)?.toInt(),
  churchName: json['churchName'] as String?,
  recurrence: json['recurrence'] as String?,
  highlighted: json['highlighted'] as bool?,
  together: (json['together'] as List<dynamic>?)?.map((e) => e as String).toList(),
);

Map<String, dynamic> _$OccurrenceApiModelToJson(OccurrenceApiModel instance) => <String, dynamic>{
  'eventId': instance.eventId,
  'date': instance.date,
  'startTime': instance.startTime,
  'endTime': instance.endTime,
  'name': instance.name,
  'description': instance.description,
  'type': instance.type,
  'priority': instance.priority,
  'churchId': instance.churchId,
  'churchName': instance.churchName,
  'recurrence': instance.recurrence,
  'highlighted': instance.highlighted,
  'together': instance.together,
};

EventInput _$EventInputFromJson(Map<String, dynamic> json) => EventInput(
  churchId: (json['churchId'] as num?)?.toInt(),
  name: json['name'] as String?,
  type: json['type'] as String?,
  description: json['description'] as String?,
  instagramUrl: json['instagramUrl'] as String?,
  facebookUrl: json['facebookUrl'] as String?,
  startDate: json['startDate'] as String?,
  startTime: json['startTime'] as String?,
  endTime: json['endTime'] as String?,
  recurrence: json['recurrence'] as String?,
  repeatInterval: (json['repeatInterval'] as num?)?.toInt(),
  weekDays: (json['weekDays'] as List<dynamic>?)?.map((e) => (e as num).toInt()).toList(),
  monthMode: json['monthMode'] as String?,
  monthDay: (json['monthDay'] as num?)?.toInt(),
  monthWeek: (json['monthWeek'] as num?)?.toInt(),
  monthWeekday: (json['monthWeekday'] as num?)?.toInt(),
  untilDate: json['untilDate'] as String?,
  occurrenceCount: (json['occurrenceCount'] as num?)?.toInt(),
  priority: (json['priority'] as num?)?.toInt(),
);

Map<String, dynamic> _$EventInputToJson(EventInput instance) => <String, dynamic>{
  'churchId': ?instance.churchId,
  'name': ?instance.name,
  'type': ?instance.type,
  'description': ?instance.description,
  'instagramUrl': ?instance.instagramUrl,
  'facebookUrl': ?instance.facebookUrl,
  'startDate': ?instance.startDate,
  'startTime': ?instance.startTime,
  'endTime': ?instance.endTime,
  'recurrence': ?instance.recurrence,
  'repeatInterval': ?instance.repeatInterval,
  'weekDays': ?instance.weekDays,
  'monthMode': ?instance.monthMode,
  'monthDay': ?instance.monthDay,
  'monthWeek': ?instance.monthWeek,
  'monthWeekday': ?instance.monthWeekday,
  'untilDate': ?instance.untilDate,
  'occurrenceCount': ?instance.occurrenceCount,
  'priority': ?instance.priority,
};

EventActiveInput _$EventActiveInputFromJson(Map<String, dynamic> json) => EventActiveInput(active: json['active'] as bool);

Map<String, dynamic> _$EventActiveInputToJson(EventActiveInput instance) => <String, dynamic>{'active': instance.active};

ConflictApiModel _$ConflictApiModelFromJson(Map<String, dynamic> json) => ConflictApiModel(
  date: json['date'] as String?,
  startTime: json['startTime'] as String?,
  eventId: (json['eventId'] as num).toInt(),
  name: json['name'] as String?,
  priority: (json['priority'] as num?)?.toInt(),
);

Map<String, dynamic> _$ConflictApiModelToJson(ConflictApiModel instance) => <String, dynamic>{
  'date': instance.date,
  'startTime': instance.startTime,
  'eventId': instance.eventId,
  'name': instance.name,
  'priority': instance.priority,
};

ConflictsApiModel _$ConflictsApiModelFromJson(Map<String, dynamic> json) => ConflictsApiModel(
  total: (json['total'] as num?)?.toInt(),
  items: (json['items'] as List<dynamic>?)?.map((e) => ConflictApiModel.fromJson(e as Map<String, dynamic>)).toList(),
);

Map<String, dynamic> _$ConflictsApiModelToJson(ConflictsApiModel instance) => <String, dynamic>{
  'total': instance.total,
  'items': instance.items?.map((e) => e.toJson()).toList(),
};
