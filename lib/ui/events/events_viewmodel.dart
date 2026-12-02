import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/church/church_context_notifier.dart';
import 'package:echurch_desktop/core/command.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/data/repositories/event/event_repository.dart';
import 'package:echurch_desktop/domain/models/church/church_summary.dart';
import 'package:echurch_desktop/domain/models/event/church_event.dart';
import 'package:flutter/foundation.dart';

/// Aba da tela Eventos: a agenda da semana ou os eventos cadastrados.
enum EventsTab { agenda, registered }

/// Argumentos de salvar e de conferir encontros: [id] nulo = cadastro novo.
typedef EventSaveArgs = ({int? id, EventDraft draft});

/// Eventos (menu Eventos; todos veem, Secretaria/Administrador cadastram): a agenda da semana (seg a dom, com as repetições e
/// o destaque quando dois eventos caem no mesmo dia e horário) e a lista dos eventos cadastrados, com editar e encerrar.
class EventsViewModel({
  required final EventRepository _repository,
  required final ChurchContextNotifier _churchContext,
  required final AuthSessionNotifier _session,
  final DateTime Function() _now = DateTime.now,
}) extends ChangeNotifier implements ViewModelInitializable {
  final _log = AppLogger('EventsViewModel');

  late final loadAgenda = Command0<void>(_loadAgenda);
  late final loadEvents = Command0<void>(_loadEvents);

  /// Os encontros do evento em cadastro com os existentes (para avisar antes de salvar).
  late final checkConflicts = Command1<EventConflicts, EventSaveArgs>((args) => _repository.conflicts(args.draft, ignoreId: args.id));
  late final save = Command1<ChurchEventItem, EventSaveArgs>(_save);
  late final setActive = Command1<ChurchEventItem, ChurchEventItem>(_setActive);

  var _tab = EventsTab.agenda;

  /// Igreja do filtro: começa na igreja em uso; nulo = todas as que o usuário alcança.
  late int? _churchId = _churchContext.selected?.id;

  /// A segunda-feira da semana da agenda.
  late DateTime _weekStart = mondayOf(_now());
  var _occurrences = const <EventOccurrence>[];
  var _events = const <ChurchEventItem>[];
  var _includeInactive = false;

  @override
  void init() {
    loadAgenda.execute();
    loadEvents.execute();
  }

  static DateTime mondayOf(DateTime date) {
    final day = DateTime(date.year, date.month, date.day);
    return day.subtract(Duration(days: day.weekday - DateTime.monday));
  }

  EventsTab get tab => _tab;
  int? get churchId => _churchId;
  List<ChurchSummary> get churches => _churchContext.churches;
  bool get canFilterChurch => _churchContext.churches.length > 1;

  /// Mostra a igreja em cada evento ("Todas as igrejas").
  bool get showChurch => _churchId == null && canFilterChurch;
  bool get canManage => _session.user?.canManage ?? false;

  DateTime get weekStart => _weekStart;
  List<DateTime> get weekDays => [for (var i = 0; i < 7; i++) DateTime(_weekStart.year, _weekStart.month, _weekStart.day + i)];
  DateTime get today {
    final now = _now();
    return DateTime(now.year, now.month, now.day);
  }

  bool get isThisWeek => _weekStart == mondayOf(_now());

  List<EventOccurrence> get occurrences => _occurrences;
  List<ChurchEventItem> get events => _events;
  bool get includeInactive => _includeInactive;

  /// As ocorrências do dia, na ordem do horário (o destaque primeiro).
  List<EventOccurrence> occurrencesOn(DateTime day) => [
    for (final occurrence in _occurrences)
      if (occurrence.date == day) occurrence,
  ];

  /// O evento cadastrado de uma ocorrência (para editar pela agenda); nulo se não está na lista.
  ChurchEventItem? eventOf(int eventId) => _events.where((event) => event.id == eventId).firstOrNull;

  /// O que um cadastro novo já traz: a igreja do filtro (ou a em uso) e hoje.
  EventDraft get newDraft => EventDraft(churchId: _churchId ?? _churchContext.selected?.id, startDate: today);

  void setTab(EventsTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    notifyListeners();
  }

  void setChurch(int? churchId) {
    if (churchId == _churchId) return;
    _churchId = churchId;
    loadAgenda.execute();
    loadEvents.execute();
  }

  void previousWeek() => _moveWeek(-7);
  void nextWeek() => _moveWeek(7);
  void thisWeek() {
    final monday = mondayOf(_now());
    if (monday == _weekStart) return;
    _weekStart = monday;
    loadAgenda.execute();
  }

  void _moveWeek(int days) {
    _weekStart = DateTime(_weekStart.year, _weekStart.month, _weekStart.day + days);
    loadAgenda.execute();
  }

  void setIncludeInactive(bool value) {
    if (value == _includeInactive) return;
    _includeInactive = value;
    loadEvents.execute();
  }

  Future<Result<void>> _loadAgenda() async {
    try {
      final days = weekDays;
      switch (await _repository.agenda(churchId: _churchId, from: days.first, to: days.last)) {
        case Ok(:final value):
          _occurrences = value;
          return Result.done;
        case Error(:final error):
          _log.error('Falha ao carregar a agenda', error: error, stackTrace: error.stackTrace);
          return Result.error(error);
      }
    } finally {
      notifyListeners();
    }
  }

  Future<Result<void>> _loadEvents() async {
    try {
      switch (await _repository.list(churchId: _churchId, includeInactive: _includeInactive)) {
        case Ok(:final value):
          _events = value;
          return Result.done;
        case Error(:final error):
          _log.error('Falha ao carregar os eventos', error: error, stackTrace: error.stackTrace);
          return Result.error(error);
      }
    } finally {
      notifyListeners();
    }
  }

  Future<Result<ChurchEventItem>> _save(EventSaveArgs args) async {
    final result = await _repository.save(args.id, args.draft);
    if (result case Ok()) {
      await loadEvents.execute();
      await loadAgenda.execute();
    }
    return result;
  }

  Future<Result<ChurchEventItem>> _setActive(ChurchEventItem event) async {
    final result = await _repository.setActive(event.id, !event.active);
    if (result case Ok()) {
      await loadEvents.execute();
      await loadAgenda.execute();
    }
    return result;
  }

  @override
  void dispose() {
    loadAgenda.dispose();
    loadEvents.dispose();
    checkConflicts.dispose();
    save.dispose();
    setActive.dispose();
    super.dispose();
  }
}
