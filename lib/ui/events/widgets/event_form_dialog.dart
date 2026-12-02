import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/event/church_event.dart';
import 'package:echurch_desktop/ui/core/share/app_date_picker.dart';
import 'package:echurch_desktop/ui/core/share/app_error_banner.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/events/events_viewmodel.dart';
import 'package:echurch_desktop/ui/members/form/widgets/form_fields.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

String _date(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

/// "HH:mm" válido (00:00 a 23:59).
bool _isTime(String value) {
  final match = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(value.trim());
  if (match == null) return false;
  return int.parse(match.group(1)!) < 24 && int.parse(match.group(2)!) < 60;
}

/// Link opcional: vazio, ou começando com http:// ou https://.
bool _isLink(String value) => value.trim().isEmpty || RegExp(r'^https?://\S+$', caseSensitive: false).hasMatch(value.trim());

/// Como termina a repetição.
enum _Ending { never, onDate, afterCount }

/// Cadastra ([event] nulo) ou altera um evento, com a repetição personalizada (a cada N dias, semanas nos dias marcados,
/// meses num dia ou na Nª dia-da-semana, ou anos; termina nunca, numa data ou depois de N vezes) e os links das postagens.
/// Antes de salvar, confere se ele cai no mesmo dia e horário de outros (os dois aparecem; o de maior prioridade fica em
/// destaque) e pede confirmação. Fecha devolvendo `true` quando salvou.
class const EventFormDialog({super.key, required final EventsViewModel viewModel, final ChurchEventItem? event}) extends StatefulWidget {
  static const maxName = 150;
  static const maxDescription = 500;
  static const maxLink = 500;

  static Future<bool?> show(BuildContext context, {required EventsViewModel viewModel, ChurchEventItem? event}) => showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => EventFormDialog(viewModel: viewModel, event: event),
  );

  @override
  State<EventFormDialog> createState() => _EventFormDialogState();
}

class _EventFormDialogState extends State<EventFormDialog> {
  late final ChurchEventItem? _event = widget.event;
  late final _name = TextEditingController(text: _event?.name ?? '');
  late final _description = TextEditingController(text: _event?.description ?? '');
  late final _instagram = TextEditingController(text: _event?.instagramUrl ?? '');
  late final _facebook = TextEditingController(text: _event?.facebookUrl ?? '');
  late final _start = TextEditingController(text: _event?.startTime ?? '');
  late final _end = TextEditingController(text: _event?.endTime ?? '');
  late final _interval = TextEditingController(text: '${_event?.repeatInterval ?? 1}');
  late final _monthDay = TextEditingController(text: '${_event?.monthDay ?? _startDate.day}');
  late final _count = TextEditingController(text: _event?.occurrenceCount?.toString() ?? '10');
  late EventType _type = _event?.type ?? EventType.service;
  late int? _churchId = _event?.churchId ?? widget.viewModel.newDraft.churchId;
  late DateTime _startDate = _event?.startDate ?? widget.viewModel.newDraft.startDate!;
  late EventRecurrence _recurrence = _event?.recurrence ?? EventRecurrence.none;
  late Set<int> _weekDays = {...?_event?.weekDays};
  late EventMonthMode _monthMode = _event?.monthMode ?? EventMonthMode.weekday;
  late int _monthWeek = _event?.monthWeek ?? EventCalendar.weekOfMonth(_startDate).clamp(1, 5);
  late int _monthWeekday = _event?.monthWeekday ?? _startDate.weekday;
  late DateTime? _untilDate = _event?.untilDate;
  late _Ending _ending = _event?.untilDate != null ? _Ending.onDate : (_event?.occurrenceCount != null ? _Ending.afterCount : _Ending.never);
  late int _priority = _event?.priority ?? 0;
  var _errors = const <String, String>{};
  String? _error;
  var _busy = false;

  bool get _isNew => _event == null;

  List<TextEditingController> get _controllers => [_name, _description, _instagram, _facebook, _start, _end, _interval, _monthDay, _count];

  @override
  void initState() {
    super.initState();
    for (final controller in _controllers) {
      controller.addListener(() => setState(() => _error = null));
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  EventDraft get _draft => EventDraft(
    churchId: _churchId,
    name: _name.text,
    type: _type,
    description: _description.text,
    instagramUrl: _instagram.text,
    facebookUrl: _facebook.text,
    startDate: _startDate,
    startTime: _start.text,
    endTime: _end.text,
    recurrence: _recurrence,
    repeatInterval: int.tryParse(_interval.text) ?? 1,
    weekDays: (_weekDays.isEmpty ? {_startDate.weekday} : _weekDays).toList()..sort(),
    monthMode: _monthMode,
    monthDay: int.tryParse(_monthDay.text),
    monthWeek: _monthWeek,
    monthWeekday: _monthWeekday,
    untilDate: _ending == _Ending.onDate ? _untilDate : null,
    occurrenceCount: _ending == _Ending.afterCount ? int.tryParse(_count.text) : null,
    priority: _priority,
  );

  /// O que dá para conferir aqui (a API confere tudo de novo).
  Map<String, String> _localErrors() {
    final interval = int.tryParse(_interval.text);
    final day = int.tryParse(_monthDay.text);
    final count = int.tryParse(_count.text);
    final repeats = _recurrence != EventRecurrence.none;
    return {
      if (_name.text.trim().isEmpty) 'name': 'Informe o nome do evento.',
      if (_churchId == null) 'churchId': 'Escolha a igreja.',
      if (!_isTime(_start.text)) 'startTime': 'Informe o início (HH:mm).',
      if (_end.text.trim().isNotEmpty && !_isTime(_end.text)) 'endTime': 'Horário inválido (HH:mm).',
      if (_isTime(_start.text) && _isTime(_end.text) && _end.text.compareTo(_start.text) <= 0) 'endTime': 'O término deve ser depois do início.',
      if (repeats && (interval == null || interval < 1 || interval > 99)) 'repeatInterval': 'De 1 a 99.',
      if (_recurrence == EventRecurrence.monthly && _monthMode == EventMonthMode.day && (day == null || day < 1 || day > 31)) 'monthDay': 'Dia de 1 a 31.',
      if (repeats && _ending == _Ending.onDate && _untilDate == null) 'untilDate': 'Escolha a data do fim.',
      if (repeats && _ending == _Ending.afterCount && (count == null || count < 1 || count > 999)) 'occurrenceCount': 'De 1 a 999 vezes.',
      if (!_isLink(_instagram.text)) 'instagramUrl': 'Link inválido (comece com https://).',
      if (!_isLink(_facebook.text)) 'facebookUrl': 'Link inválido (comece com https://).',
    };
  }

  Future<void> _pickDate() async {
    final picked = await showAppDatePicker(context: context, initialDate: _startDate, firstDate: DateTime(2000), lastDate: DateTime(2100), helpText: 'Data');
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _pickUntil() async {
    final picked = await showAppDatePicker(context: context, initialDate: _untilDate ?? _startDate, firstDate: _startDate, lastDate: DateTime(2100), helpText: 'Termina em');
    if (picked != null) setState(() => _untilDate = picked);
  }

  /// Ao escolher a repetição, os detalhes começam pela data (o dia da semana, o dia do mês, a semana do mês).
  void _setRecurrence(EventRecurrence recurrence) => setState(() {
    _recurrence = recurrence;
    if (recurrence == EventRecurrence.weekly && _weekDays.isEmpty) _weekDays = {_startDate.weekday};
  });

  Future<void> _submit() async {
    final local = _localErrors();
    if (local.isNotEmpty) {
      setState(() => _errors = local);
      return;
    }
    setState(() {
      _busy = true;
      _errors = const {};
      _error = null;
    });
    final args = (id: _event?.id, draft: _draft);
    final viewModel = widget.viewModel;

    await viewModel.checkConflicts.execute(args);
    final conflicts = viewModel.checkConflicts.result;
    viewModel.checkConflicts.clearResult();
    if (!mounted) return;
    if (conflicts case Ok(:final value) when value.total > 0) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (_) => _ConflictsDialog(conflicts: value, priority: _priority, name: _name.text.trim()),
      );
      if (!mounted) return;
      if (proceed != true) {
        setState(() => _busy = false);
        return;
      }
    } else if (conflicts case Error(:final error)) {
      _fail(error);
      return;
    }

    await viewModel.save.execute(args);
    final saved = viewModel.save.result;
    viewModel.save.clearResult();
    if (!mounted) return;
    switch (saved) {
      case Ok():
        Navigator.of(context).pop(true);
      case Error(:final error):
        _fail(error);
      case null:
        setState(() => _busy = false);
    }
  }

  void _fail(AppException error) => setState(() {
    _busy = false;
    if (error is ValidationException && error.fields.isNotEmpty) {
      _errors = error.fields;
    } else {
      _error = ErrorMessages.of(error);
    }
  });

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    return AlertDialog(
      icon: const Icon(Icons.event_outlined, color: AppColors.primary),
      title: Text(_isNew ? 'Novo evento' : 'Editar evento'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 600, maxWidth: 640),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            spacing: 14,
            children: [
              TextField(
                controller: _name,
                enabled: !_busy,
                autofocus: _isNew,
                maxLength: EventFormDialog.maxName,
                decoration: InputDecoration(labelText: 'Nome *', hintText: 'Ex.: Culto da Família, Santa Ceia, Retiro', errorText: _errors['name']),
              ),
              Row(
                spacing: 12,
                crossAxisAlignment: .start,
                children: [
                  Expanded(
                    child: DropdownButtonFormField<EventType>(
                      key: ValueKey('event-type-$_type'),
                      initialValue: _type,
                      decoration: InputDecoration(labelText: 'Tipo', errorText: _errors['type']),
                      items: [for (final type in EventType.values) DropdownMenuItem(value: type, child: Text(type.label))],
                      onChanged: _busy ? null : (type) => setState(() => _type = type ?? _type),
                    ),
                  ),
                  if (viewModel.canFilterChurch)
                    Expanded(
                      child: DropdownButtonFormField<int>(
                        key: ValueKey('event-church-$_churchId'),
                        initialValue: _churchId,
                        isExpanded: true,
                        decoration: InputDecoration(labelText: 'Igreja *', errorText: _errors['churchId']),
                        items: [
                          for (final church in viewModel.churches)
                            DropdownMenuItem(
                              value: church.id,
                              child: Text(church.name, overflow: .ellipsis),
                            ),
                        ],
                        onChanged: _busy ? null : (id) => setState(() => _churchId = id),
                      ),
                    ),
                ],
              ),
              Row(
                spacing: 12,
                crossAxisAlignment: .start,
                children: [
                  Expanded(
                    child: InkWell(
                      key: const ValueKey('event-date'),
                      onTap: _busy ? null : _pickDate,
                      borderRadius: BorderRadius.circular(8),
                      child: InputDecorator(
                        decoration: InputDecoration(
                          labelText: _recurrence == EventRecurrence.none ? 'Data *' : 'Começa em *',
                          suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
                          errorText: _errors['startDate'],
                        ),
                        child: Text(_date(_startDate)),
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('event-start'),
                      controller: _start,
                      enabled: !_busy,
                      inputFormatters: [MaskFormatter('##:##')],
                      decoration: InputDecoration(labelText: 'Início *', hintText: '19:00', errorText: _errors['startTime']),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('event-end'),
                      controller: _end,
                      enabled: !_busy,
                      inputFormatters: [MaskFormatter('##:##')],
                      decoration: InputDecoration(labelText: 'Término', hintText: 'opcional', errorText: _errors['endTime']),
                    ),
                  ),
                ],
              ),
              _RecurrenceEditor(
                enabled: !_busy,
                startDate: _startDate,
                recurrence: _recurrence,
                interval: _interval,
                weekDays: _weekDays,
                monthMode: _monthMode,
                monthDay: _monthDay,
                monthWeek: _monthWeek,
                monthWeekday: _monthWeekday,
                ending: _ending,
                untilDate: _untilDate,
                count: _count,
                errors: _errors,
                onRecurrence: _setRecurrence,
                onToggleDay: (day) => setState(() => _weekDays.contains(day) ? _weekDays.remove(day) : _weekDays.add(day)),
                onMonthMode: (mode) => setState(() => _monthMode = mode),
                onMonthWeek: (week) => setState(() => _monthWeek = week),
                onMonthWeekday: (day) => setState(() => _monthWeekday = day),
                onEnding: (ending) => setState(() => _ending = ending),
                onPickUntil: _pickUntil,
              ),
              _PriorityField(priority: _priority, onChanged: _busy ? null : (value) => setState(() => _priority = value)),
              TextField(
                controller: _description,
                enabled: !_busy,
                minLines: 2,
                maxLines: 4,
                maxLength: EventFormDialog.maxDescription,
                decoration: InputDecoration(labelText: 'Descrição', hintText: 'Opcional: tema, preletor, local...', alignLabelWithHint: true, errorText: _errors['description']),
              ),
              Row(
                spacing: 12,
                crossAxisAlignment: .start,
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('event-instagram'),
                      controller: _instagram,
                      enabled: !_busy,
                      maxLength: EventFormDialog.maxLink,
                      decoration: InputDecoration(
                        labelText: 'Postagem no Instagram',
                        hintText: 'https://www.instagram.com/p/...',
                        prefixIcon: const Icon(Icons.photo_camera_outlined, size: 20),
                        errorText: _errors['instagramUrl'],
                        counterText: '',
                      ),
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      key: const ValueKey('event-facebook'),
                      controller: _facebook,
                      enabled: !_busy,
                      maxLength: EventFormDialog.maxLink,
                      decoration: InputDecoration(
                        labelText: 'Postagem no Facebook',
                        hintText: 'https://www.facebook.com/...',
                        prefixIcon: const Icon(Icons.facebook, size: 20),
                        errorText: _errors['facebookUrl'],
                        counterText: '',
                      ),
                    ),
                  ),
                ],
              ),
              if (_error case final message?) AppErrorBanner(message: message),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _busy ? null : _submit,
          child: _busy ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Text(_isNew ? 'Cadastrar' : 'Salvar'),
        ),
      ],
    );
  }
}

/// A repetição personalizada: tipo, "a cada N", os dias da semana (semanal), dia do mês ou Nª dia-da-semana (mensal) e como
/// termina (nunca, numa data, depois de N vezes).
class const _RecurrenceEditor({
  required final bool enabled,
  required final DateTime startDate,
  required final EventRecurrence recurrence,
  required final TextEditingController interval,
  required final Set<int> weekDays,
  required final EventMonthMode monthMode,
  required final TextEditingController monthDay,
  required final int monthWeek,
  required final int monthWeekday,
  required final _Ending ending,
  required final DateTime? untilDate,
  required final TextEditingController count,
  required final Map<String, String> errors,
  required final ValueChanged<EventRecurrence> onRecurrence,
  required final ValueChanged<int> onToggleDay,
  required final ValueChanged<EventMonthMode> onMonthMode,
  required final ValueChanged<int> onMonthWeek,
  required final ValueChanged<int> onMonthWeekday,
  required final ValueChanged<_Ending> onEnding,
  required final VoidCallback onPickUntil,
}) extends StatelessWidget {
  static final _digits = [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)];

  @override
  Widget build(BuildContext context) {
    final repeats = recurrence != EventRecurrence.none;
    return Container(
      padding: const .all(14),
      decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(10)),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            crossAxisAlignment: .start,
            children: [
              Expanded(
                flex: 3,
                child: DropdownButtonFormField<EventRecurrence>(
                  key: ValueKey('event-recurrence-$recurrence'),
                  initialValue: recurrence,
                  decoration: const InputDecoration(labelText: 'Repetição', prefixIcon: Icon(Icons.event_repeat_outlined, size: 20)),
                  items: [for (final item in EventRecurrence.values) DropdownMenuItem(value: item, child: Text(item.label))],
                  onChanged: enabled ? (value) => onRecurrence(value ?? recurrence) : null,
                ),
              ),
              if (repeats)
                Expanded(
                  flex: 2,
                  child: TextField(
                    key: const ValueKey('event-interval'),
                    controller: interval,
                    enabled: enabled,
                    inputFormatters: _digits,
                    decoration: InputDecoration(labelText: 'A cada', suffixText: recurrence.unit, errorText: errors['repeatInterval']),
                  ),
                ),
            ],
          ),
          if (recurrence == EventRecurrence.weekly) _WeekDaysField(selected: weekDays, enabled: enabled, onToggle: onToggleDay, error: errors['weekDays']),
          if (recurrence == EventRecurrence.monthly)
            _MonthField(
              enabled: enabled,
              mode: monthMode,
              day: monthDay,
              week: monthWeek,
              weekday: monthWeekday,
              dayError: errors['monthDay'],
              onMode: onMonthMode,
              onWeek: onMonthWeek,
              onWeekday: onMonthWeekday,
            ),
          if (recurrence == EventRecurrence.yearly)
            Text(
              'Todo ano em ${startDate.day.toString().padLeft(2, '0')}/${startDate.month.toString().padLeft(2, '0')} (o dia e o mês da data).',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          if (repeats)
            _EndingField(
              enabled: enabled,
              ending: ending,
              untilDate: untilDate,
              count: count,
              untilError: errors['untilDate'],
              countError: errors['occurrenceCount'],
              onEnding: onEnding,
              onPickUntil: onPickUntil,
            ),
        ],
      ),
    );
  }
}

/// Semanal: os dias marcados (S T Q Q S S D).
class const _WeekDaysField({required final Set<int> selected, required final bool enabled, required final ValueChanged<int> onToggle, final String? error}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    spacing: 6,
    children: [
      const Text('Nos dias', style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
      Row(
        spacing: 6,
        children: [
          for (var day = 1; day <= 7; day++)
            Tooltip(
              message: EventCalendar.weekdays[day - 1],
              child: FilterChip(
                key: ValueKey('event-weekday-$day'),
                showCheckmark: false,
                label: Text(EventCalendar.weekdayLetters[day - 1]),
                selected: selected.contains(day),
                onSelected: enabled ? (_) => onToggle(day) : null,
              ),
            ),
        ],
      ),
      if (error != null) Text(error!, style: const TextStyle(color: AppColors.error, fontSize: 12)),
    ],
  );
}

/// Mensal: "no dia N" ou "no [1º..4º, último] [dia da semana]".
class const _MonthField({
  required final bool enabled,
  required final EventMonthMode mode,
  required final TextEditingController day,
  required final int week,
  required final int weekday,
  final String? dayError,
  required final ValueChanged<EventMonthMode> onMode,
  required final ValueChanged<int> onWeek,
  required final ValueChanged<int> onWeekday,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 10,
    children: [
      SegmentedButton<EventMonthMode>(
        key: const ValueKey('event-month-mode'),
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: EventMonthMode.weekday, label: Text('Num dia da semana')),
          ButtonSegment(value: EventMonthMode.day, label: Text('Num dia do mês')),
        ],
        selected: {mode},
        onSelectionChanged: enabled ? (selection) => onMode(selection.first) : null,
      ),
      if (mode == EventMonthMode.day)
        SizedBox(
          width: 160,
          child: TextField(
            key: const ValueKey('event-month-day'),
            controller: day,
            enabled: enabled,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
            decoration: InputDecoration(labelText: 'No dia', helperText: 'Mês mais curto: o último dia', errorText: dayError),
          ),
        )
      else
        Row(
          spacing: 12,
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                key: ValueKey('event-month-week-$week-$weekday'),
                initialValue: week,
                decoration: const InputDecoration(labelText: 'Na semana'),
                items: [
                  for (var item = 1; item <= 5; item++) DropdownMenuItem(value: item, child: Text(EventCalendar.position(item, weekday))),
                ],
                onChanged: enabled ? (value) => onWeek(value ?? week) : null,
              ),
            ),
            Expanded(
              child: DropdownButtonFormField<int>(
                key: ValueKey('event-month-weekday-$weekday'),
                initialValue: weekday,
                decoration: const InputDecoration(labelText: 'Dia da semana'),
                items: [
                  for (var item = 1; item <= 7; item++) DropdownMenuItem(value: item, child: Text(EventCalendar.weekdays[item - 1])),
                ],
                onChanged: enabled ? (value) => onWeekday(value ?? weekday) : null,
              ),
            ),
          ],
        ),
    ],
  );
}

/// Como termina: nunca, numa data ou depois de N vezes.
class const _EndingField({
  required final bool enabled,
  required final _Ending ending,
  required final DateTime? untilDate,
  required final TextEditingController count,
  final String? untilError,
  final String? countError,
  required final ValueChanged<_Ending> onEnding,
  required final VoidCallback onPickUntil,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    spacing: 10,
    children: [
      SegmentedButton<_Ending>(
        key: const ValueKey('event-ending'),
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: _Ending.never, label: Text('Nunca termina')),
          ButtonSegment(value: _Ending.onDate, label: Text('Termina em')),
          ButtonSegment(value: _Ending.afterCount, label: Text('Depois de')),
        ],
        selected: {ending},
        onSelectionChanged: enabled ? (selection) => onEnding(selection.first) : null,
      ),
      if (ending == _Ending.onDate)
        SizedBox(
          width: 220,
          child: InkWell(
            key: const ValueKey('event-until'),
            onTap: enabled ? onPickUntil : null,
            borderRadius: BorderRadius.circular(8),
            child: InputDecorator(
              decoration: InputDecoration(labelText: 'Termina em', suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18), errorText: untilError),
              child: Text(untilDate == null ? 'Escolha a data' : _date(untilDate!), style: TextStyle(color: untilDate == null ? AppColors.textSecondary : null)),
            ),
          ),
        ),
      if (ending == _Ending.afterCount)
        SizedBox(
          width: 160,
          child: TextField(
            key: const ValueKey('event-count'),
            controller: count,
            enabled: enabled,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
            decoration: InputDecoration(labelText: 'Depois de', suffixText: 'vezes', errorText: countError),
          ),
        ),
    ],
  );
}

/// Prioridade: decide o destaque quando coincide com outro evento no mesmo dia e horário.
class const _PriorityField({required final int priority, final ValueChanged<int>? onChanged}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .start,
    spacing: 6,
    children: [
      const Text(
        'Prioridade (destaque quando coincide com outro evento no mesmo dia e horário)',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
      ),
      SegmentedButton<int>(
        key: const ValueKey('event-priority'),
        showSelectedIcon: false,
        segments: [
          for (var value = 0; value < EventPriority.labels.length; value++)
            ButtonSegment(
              value: value,
              icon: Icon(value == 0 ? Icons.star_border : (value == 1 ? Icons.star_half : Icons.star), size: 18),
              label: Text(EventPriority.labels[value]),
            ),
        ],
        selected: {priority},
        onSelectionChanged: onChanged == null ? null : (selection) => onChanged!(selection.first),
      ),
    ],
  );
}

/// O aviso de que o evento cai no mesmo dia e horário de outros: lista as primeiras datas e diz quem fica em destaque.
class const _ConflictsDialog({required final EventConflicts conflicts, required final int priority, required final String name}) extends StatelessWidget {
  static const _weekdays = ['seg', 'ter', 'qua', 'qui', 'sex', 'sáb', 'dom'];

  @override
  Widget build(BuildContext context) {
    final shown = conflicts.items.take(6).toList();
    final highest = conflicts.items.fold<int>(0, (max, item) => item.priority > max ? item.priority : max);
    final verdict = priority > highest
        ? '“$name” fica em destaque (prioridade ${EventPriority.label(priority)}).'
        : priority < highest
        ? 'O outro evento fica em destaque (prioridade ${EventPriority.label(highest)}). Para destacar “$name”, aumente a prioridade.'
        : 'As prioridades são iguais: fica em destaque o culto especial ou evento antes do culto, e o que não se repete antes do que se repete.';
    return AlertDialog(
      icon: const Icon(Icons.event_repeat_outlined, color: AppColors.warning),
      title: Text(conflicts.total == 1 ? 'Coincide com outro evento' : 'Coincide com outros eventos em ${conflicts.total} datas'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .start,
          spacing: 10,
          children: [
            const Text('No mesmo dia e horário já acontece:', style: TextStyle(color: AppColors.textSecondary)),
            for (final item in shown)
              Text(
                '${_weekdays[item.date.weekday - 1]} ${_date(item.date)}  ${item.startTime}  —  ${item.name}  (prioridade ${EventPriority.label(item.priority)})',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            if (conflicts.total > shown.length) Text('e mais ${conflicts.total - shown.length} data(s).', style: const TextStyle(color: AppColors.textSecondary)),
            Text('Os dois aparecem na agenda. $verdict', style: const TextStyle(color: AppColors.textPrimary, height: 1.4)),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Voltar e ajustar')),
        FilledButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Salvar assim mesmo')),
      ],
    );
  }
}
