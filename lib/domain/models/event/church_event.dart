import 'package:equatable/equatable.dart';

/// Tipo de evento (cultos regulares e especiais ficam no mesmo cadastro).
enum EventType {
  service('SERVICE', 'Culto'),
  specialService('SPECIAL_SERVICE', 'Culto especial'),
  event('EVENT', 'Evento');

  const EventType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static EventType fromApi(String? value) => values.firstWhere((type) => type.apiValue == value, orElse: () => event);
}

/// Repetição personalizada: não repete, ou a cada N dias, semanas (nos dias marcados), meses (num dia ou na Nª dia-da-semana)
/// ou anos (no dia e mês da data inicial).
enum EventRecurrence {
  none('NONE', 'Não repete', ''),
  daily('DAILY', 'Diariamente', 'dia(s)'),
  weekly('WEEKLY', 'Semanalmente', 'semana(s)'),
  monthly('MONTHLY', 'Mensalmente', 'mês(es)'),
  yearly('YEARLY', 'Anualmente', 'ano(s)');

  const EventRecurrence(this.apiValue, this.label, this.unit);

  final String apiValue;
  final String label;

  /// A unidade do "a cada N": "semana(s)".
  final String unit;

  static EventRecurrence fromApi(String? value) => values.firstWhere((recurrence) => recurrence.apiValue == value, orElse: () => none);
}

/// Repetição mensal: num dia do mês ("dia 15") ou numa semana e dia da semana ("3º domingo", "última sexta").
enum EventMonthMode {
  day('DAY'),
  weekday('WEEKDAY');

  const EventMonthMode(this.apiValue);

  final String apiValue;

  static EventMonthMode? fromApi(String? value) => values.where((mode) => mode.apiValue == value).firstOrNull;
}

/// Nomes dos dias da semana (ISO: 1 = segunda ... 7 = domingo) e das semanas do mês.
abstract final class EventCalendar {
  static const weekdays = ['segunda', 'terça', 'quarta', 'quinta', 'sexta', 'sábado', 'domingo'];
  static const weekdayLetters = ['S', 'T', 'Q', 'Q', 'S', 'S', 'D'];

  /// A semana do mês da data (1 a 5): 1º, 2º... domingo.
  static int weekOfMonth(DateTime date) => (date.day - 1) ~/ 7 + 1;

  /// "1º", "2ª", "último", "última" para a semana (5 = a última) e o dia (segunda a sexta são femininos).
  static String position(int week, int weekday) {
    final feminine = weekday <= DateTime.friday;
    return week >= 5 ? (feminine ? 'última' : 'último') : '$week${feminine ? 'ª' : 'º'}';
  }
}

/// Prioridade: decide o destaque quando dois eventos caem no mesmo dia e horário (os dois aparecem).
abstract final class EventPriority {
  static const labels = ['Normal', 'Alta', 'Máxima'];

  static String label(int priority) => labels[priority.clamp(0, labels.length - 1)];
}

/// Um evento cadastrado. [startTime]/[endTime] em "HH:mm"; [schedule]: o quando por extenso (vem da API);
/// [nextDate]: a próxima data a partir de hoje (nula se já passou ou encerrado); [weekDays] ISO (1 = segunda).
class const ChurchEventItem({
  required final int id,
  required final int churchId,
  final String churchName = '',
  required final String name,
  required final EventType type,
  final String? description,
  final String? instagramUrl,
  final String? facebookUrl,
  required final DateTime startDate,
  required final String startTime,
  final String? endTime,
  final EventRecurrence recurrence = EventRecurrence.none,
  final int repeatInterval = 1,
  final List<int> weekDays = const [],
  final EventMonthMode? monthMode,
  final int? monthDay,
  final int? monthWeek,
  final int? monthWeekday,
  final DateTime? untilDate,
  final int? occurrenceCount,
  final int priority = 0,
  final bool active = true,
  final String schedule = '',
  final DateTime? nextDate,
}) extends Equatable {
  @override
  List<Object?> get props => [
    id, churchId, churchName, name, type, description, instagramUrl, facebookUrl, startDate, startTime, endTime, recurrence, repeatInterval, weekDays, //
    monthMode, monthDay, monthWeek, monthWeekday, untilDate, occurrenceCount, priority, active, schedule, nextDate,
  ];
}

/// O evento numa data da agenda. [highlighted]: o destaque entre os que caem no mesmo dia e horário (falso quando está
/// sozinho); [together]: os outros eventos do mesmo dia e horário; [description]: a do evento (opcional).
class const EventOccurrence({
  required final int eventId,
  required final DateTime date,
  required final String startTime,
  final String? endTime,
  required final String name,
  final String? description,
  required final EventType type,
  final int priority = 0,
  final int? churchId,
  final String churchName = '',
  final EventRecurrence recurrence = EventRecurrence.none,
  final bool highlighted = false,
  final List<String> together = const [],
}) extends Equatable {
  @override
  List<Object?> get props => [eventId, date, startTime, endTime, name, description, type, priority, churchId, churchName, recurrence, highlighted, together];
}

/// O que se cadastra ou altera. [startTime]/[endTime] em "HH:mm"; termina em [untilDate] ou depois de [occurrenceCount]
/// vezes (só um dos dois; nenhum = nunca).
class const EventDraft({
  final int? churchId,
  final String name = '',
  final EventType type = EventType.service,
  final String description = '',
  final String instagramUrl = '',
  final String facebookUrl = '',
  final DateTime? startDate,
  final String startTime = '',
  final String endTime = '',
  final EventRecurrence recurrence = EventRecurrence.none,
  final int repeatInterval = 1,
  final List<int> weekDays = const [],
  final EventMonthMode monthMode = EventMonthMode.weekday,
  final int? monthDay,
  final int? monthWeek,
  final int? monthWeekday,
  final DateTime? untilDate,
  final int? occurrenceCount,
  final int priority = 0,
}) extends Equatable {
  @override
  List<Object?> get props => [
    churchId, name, type, description, instagramUrl, facebookUrl, startDate, startTime, endTime, recurrence, repeatInterval, weekDays, monthMode, //
    monthDay, monthWeek, monthWeekday, untilDate, occurrenceCount, priority,
  ];
}

/// Um evento que já acontece no mesmo dia e horário do que está sendo cadastrado.
class const EventConflict({required final DateTime date, required final String startTime, required final int eventId, required final String name, final int priority = 0}) extends Equatable {
  @override
  List<Object?> get props => [date, startTime, eventId, name, priority];
}

/// Os encontros com os eventos existentes: [total] de datas; [items], as primeiras.
class const EventConflicts({final int total = 0, final List<EventConflict> items = const []}) extends Equatable {
  @override
  List<Object?> get props => [total, items];
}
