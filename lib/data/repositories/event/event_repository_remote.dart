import 'package:dio/dio.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/event/event_repository.dart';
import 'package:echurch_desktop/data/services/api/event_api.dart';
import 'package:echurch_desktop/data/services/api/mappers/dio_exception_mapper.dart';
import 'package:echurch_desktop/data/services/api/model/event/event_api_model.dart';
import 'package:echurch_desktop/domain/models/event/church_event.dart';

class EventRepositoryRemote({required final EventApi _api}) implements EventRepository {
  @override
  Future<Result<List<ChurchEventItem>>> list({int? churchId, bool includeInactive = false}) => _guard(() async => [for (final item in await _api.list(churchId: churchId, inactive: includeInactive ? true : null)) _toDomain(item)]);

  @override
  Future<Result<List<EventOccurrence>>> agenda({int? churchId, required DateTime from, required DateTime to}) => _guard(
    () async => [
      for (final item in await _api.agenda(churchId: churchId, from: isoDate(from), to: isoDate(to)))
        EventOccurrence(
          eventId: item.eventId,
          date: _date(item.date) ?? DateTime(1900),
          startTime: item.startTime ?? '',
          endTime: item.endTime,
          name: (item.name ?? '').trim(),
          description: (item.description ?? '').trim().isEmpty ? null : item.description!.trim(),
          type: EventType.fromApi(item.type),
          priority: item.priority ?? 0,
          churchId: item.churchId,
          churchName: item.churchName ?? '',
          recurrence: EventRecurrence.fromApi(item.recurrence),
          highlighted: item.highlighted ?? false,
          together: item.together ?? const [],
        ),
    ],
  );

  @override
  Future<Result<EventConflicts>> conflicts(EventDraft draft, {int? ignoreId}) => _guard(() async {
    final result = await _api.conflicts(_input(draft), ignoreId: ignoreId);
    return EventConflicts(
      total: result.total ?? 0,
      items: [
        for (final item in result.items ?? const <ConflictApiModel>[]) EventConflict(date: _date(item.date) ?? DateTime(1900), startTime: item.startTime ?? '', eventId: item.eventId, name: (item.name ?? '').trim(), priority: item.priority ?? 0),
      ],
    );
  });

  @override
  Future<Result<ChurchEventItem>> save(int? id, EventDraft draft) => _guard(() async => _toDomain(id == null ? await _api.create(_input(draft)) : await _api.update(id, _input(draft))));

  @override
  Future<Result<ChurchEventItem>> setActive(int id, bool active) => _guard(() async => _toDomain(await _api.setActive(id, EventActiveInput(active: active))));

  static EventInput _input(EventDraft draft) {
    final repeats = draft.recurrence != EventRecurrence.none;
    final monthly = draft.recurrence == EventRecurrence.monthly;
    final byDay = draft.monthMode == EventMonthMode.day;
    return EventInput(
      churchId: draft.churchId,
      name: draft.name.trim(),
      type: draft.type.apiValue,
      description: _text(draft.description),
      instagramUrl: _text(draft.instagramUrl),
      facebookUrl: _text(draft.facebookUrl),
      startDate: draft.startDate == null ? null : isoDate(draft.startDate!),
      startTime: draft.startTime.trim(),
      endTime: _text(draft.endTime),
      recurrence: draft.recurrence.apiValue,
      repeatInterval: repeats ? draft.repeatInterval : null,
      weekDays: draft.recurrence == EventRecurrence.weekly ? draft.weekDays : null,
      monthMode: monthly ? draft.monthMode.apiValue : null,
      monthDay: monthly && byDay ? draft.monthDay : null,
      monthWeek: monthly && !byDay ? draft.monthWeek : null,
      monthWeekday: monthly && !byDay ? draft.monthWeekday : null,
      untilDate: !repeats || draft.untilDate == null ? null : isoDate(draft.untilDate!),
      occurrenceCount: repeats ? draft.occurrenceCount : null,
      priority: draft.priority,
    );
  }

  static String? _text(String value) => value.trim().isEmpty ? null : value.trim();

  static ChurchEventItem _toDomain(EventApiModel model) => ChurchEventItem(
    id: model.id,
    churchId: model.churchId ?? 0,
    churchName: model.churchName ?? '',
    name: (model.name ?? '').trim(),
    type: EventType.fromApi(model.type),
    description: model.description,
    instagramUrl: model.instagramUrl,
    facebookUrl: model.facebookUrl,
    startDate: _date(model.startDate) ?? DateTime(1900),
    startTime: model.startTime ?? '',
    endTime: model.endTime,
    recurrence: EventRecurrence.fromApi(model.recurrence),
    repeatInterval: model.repeatInterval ?? 1,
    weekDays: model.weekDays ?? const [],
    monthMode: EventMonthMode.fromApi(model.monthMode),
    monthDay: model.monthDay,
    monthWeek: model.monthWeek,
    monthWeekday: model.monthWeekday,
    untilDate: _date(model.untilDate),
    occurrenceCount: model.occurrenceCount,
    priority: model.priority ?? 0,
    active: model.active ?? true,
    schedule: model.schedule ?? '',
    nextDate: _date(model.nextDate),
  );

  static DateTime? _date(String? value) => value == null ? null : DateTime.tryParse(value);

  /// `yyyy-MM-dd` (LocalDate da API).
  static String isoDate(DateTime date) => '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<Result<T>> _guard<T>(Future<T> Function() call) async {
    try {
      return Result.ok(await call());
    } on DioException catch (e, st) {
      return Result.error(e.toAppException(st));
    }
  }
}
