import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/domain/models/event/church_event.dart';
import 'package:echurch_desktop/ui/core/share/confirm_dialog.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/events/events_viewmodel.dart';
import 'package:echurch_desktop/ui/events/widgets/event_form_dialog.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class const EventsBindings({super.key, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => EventsViewModel(repository: context.read(), churchContext: context.read(), session: context.read()).initialized(),
    builder: (context, child) => screenBuilder(context),
  );
}

String _dayMonth(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}';
String _date(DateTime date) => '${_dayMonth(date)}/${date.year}';

/// Eventos: a agenda da semana (seg a dom; quando dois eventos caem no mesmo dia e horário, os dois aparecem e o de maior
/// prioridade fica em destaque, com a estrela) e os eventos cadastrados (cultos que se repetem, cultos especiais, eventos).
/// Todos veem; Secretaria e Administrador cadastram, alteram e encerram.
class const EventsScreen({super.key, required final EventsViewModel viewModel}) extends StatelessWidget {
  static void _show(BuildContext context, String message) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _edit(BuildContext context, ChurchEventItem? event) async {
    final saved = await EventFormDialog.show(context, viewModel: viewModel, event: event);
    if ((saved ?? false) && context.mounted) _show(context, event == null ? 'Evento cadastrado.' : 'Alterações salvas.');
  }

  Future<void> _toggleActive(BuildContext context, ChurchEventItem event) async {
    final confirmed = await ConfirmDialog.show(
      context,
      icon: event.active ? Icons.event_busy_outlined : Icons.event_available_outlined,
      color: event.active ? AppColors.error : AppColors.primary,
      title: event.active ? 'Encerrar o evento?' : 'Reativar o evento?',
      message: event.active ? '“${event.name}” sai da agenda (as próximas datas também). O cadastro fica guardado e pode ser reativado.' : '“${event.name}” volta para a agenda.',
      confirmLabel: event.active ? 'Encerrar' : 'Reativar',
    );
    if (!confirmed || !context.mounted) return;
    await viewModel.setActive.execute(event);
    final result = viewModel.setActive.result;
    viewModel.setActive.clearResult();
    if (!context.mounted) return;
    _show(context, switch (result) {
      Error(:final error) => ErrorMessages.of(error),
      _ => event.active ? '“${event.name}” encerrado.' : '“${event.name}” reativado.',
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const .symmetric(horizontal: 28, vertical: 24),
      child: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.loadAgenda, viewModel.loadEvents]),
        builder: (context, _) => Column(
          crossAxisAlignment: .stretch,
          spacing: 16,
          children: [
            const _Header(),
            _Toolbar(viewModel: viewModel, onNew: () => _edit(context, null)),
            Expanded(
              child: switch (viewModel.tab) {
                EventsTab.agenda => _WeekAgenda(viewModel: viewModel, onOpen: viewModel.canManage ? (event) => _edit(context, event) : null),
                EventsTab.registered => _EventList(
                  viewModel: viewModel,
                  onEdit: (event) => _edit(context, event),
                  onToggleActive: (event) => _toggleActive(context, event),
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class const _Header() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: .start,
    spacing: 4,
    children: [
      Text(
        'Eventos',
        style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
      ),
      Text(
        'Cultos, cultos especiais e eventos. Os que se repetem aparecem toda semana (ou todo mês) até serem encerrados.',
        style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
      ),
    ],
  );
}

/// Abas (Agenda / Eventos cadastrados), igreja, navegação da semana e "Novo evento".
class const _Toolbar({required final EventsViewModel viewModel, required final VoidCallback onNew}) extends StatelessWidget {
  static OutlineInputBorder get _border => OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: AppColors.border),
  );

  @override
  Widget build(BuildContext context) {
    final days = viewModel.weekDays;
    return Row(
      spacing: 12,
      children: [
        SegmentedButton<EventsTab>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: EventsTab.agenda, icon: Icon(Icons.view_week_outlined, size: 18), label: Text('Agenda')),
            ButtonSegment(value: EventsTab.registered, icon: Icon(Icons.list_alt_outlined, size: 18), label: Text('Eventos cadastrados')),
          ],
          selected: {viewModel.tab},
          onSelectionChanged: (selection) => viewModel.setTab(selection.first),
        ),
        if (viewModel.tab == EventsTab.agenda) ...[
          IconButton(tooltip: 'Semana anterior', onPressed: viewModel.previousWeek, icon: const Icon(Icons.chevron_left)),
          Text(
            '${_dayMonth(days.first)} a ${_date(days.last)}',
            key: const ValueKey('events-week'),
            style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
          ),
          IconButton(tooltip: 'Próxima semana', onPressed: viewModel.nextWeek, icon: const Icon(Icons.chevron_right)),
          if (!viewModel.isThisWeek) TextButton(onPressed: viewModel.thisWeek, child: const Text('Esta semana')),
        ] else
          FilterChip(
            label: const Text('Mostrar encerrados'),
            selected: viewModel.includeInactive,
            onSelected: viewModel.setIncludeInactive,
          ),
        const Spacer(),
        if (viewModel.canFilterChurch)
          SizedBox(
            width: 240,
            child: DropdownButtonFormField<int?>(
              key: ValueKey('events-church-${viewModel.churchId ?? 'todas'}'),
              initialValue: viewModel.churchId,
              isExpanded: true,
              decoration: InputDecoration(isDense: true, filled: true, fillColor: AppColors.surface, prefixIcon: const Icon(Icons.church_outlined, size: 20), border: _border, enabledBorder: _border),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Todas as igrejas')),
                for (final church in viewModel.churches)
                  DropdownMenuItem<int?>(
                    value: church.id,
                    child: Text(church.name, overflow: .ellipsis),
                  ),
              ],
              onChanged: viewModel.setChurch,
            ),
          ),
        if (viewModel.canManage) FilledButton.icon(onPressed: onNew, icon: const Icon(Icons.add, size: 18), label: const Text('Novo evento')),
      ],
    );
  }
}

/// A semana em 7 colunas (seg a dom), com os eventos de cada dia.
class const _WeekAgenda({required final EventsViewModel viewModel, final ValueChanged<ChurchEventItem>? onOpen}) extends StatelessWidget {
  static const _weekdays = ['SEG', 'TER', 'QUA', 'QUI', 'SEX', 'SÁB', 'DOM'];

  @override
  Widget build(BuildContext context) {
    final load = viewModel.loadAgenda;
    if (load.result case Error(:final error)) {
      return _LoadError(message: ErrorMessages.of(error), onRetry: load.execute);
    }
    return Row(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        for (final (index, day) in viewModel.weekDays.indexed)
          Expanded(
            child: _DayColumn(
              label: _weekdays[index],
              day: day,
              isToday: day == viewModel.today,
              occurrences: viewModel.occurrencesOn(day),
              showChurch: viewModel.showChurch,
              loading: load.running,
              onOpen: onOpen == null
                  ? null
                  : (occurrence) {
                      if (viewModel.eventOf(occurrence.eventId) case final event?) onOpen!(event);
                    },
            ),
          ),
      ],
    );
  }
}

/// Um dia da agenda: cabeçalho (dia e data; hoje em destaque) e os eventos.
class const _DayColumn({
  required final String label,
  required final DateTime day,
  required final bool isToday,
  required final List<EventOccurrence> occurrences,
  required final bool showChurch,
  required final bool loading,
  final ValueChanged<EventOccurrence>? onOpen,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: BorderSide(color: isToday ? AppColors.primary : AppColors.border, width: isToday ? 1.5 : 1),
    ),
    clipBehavior: .antiAlias,
    child: Column(
      crossAxisAlignment: .stretch,
      children: [
        Container(
          color: isToday ? AppColors.primarySubtle : AppColors.surfaceSubtle,
          padding: const .symmetric(vertical: 10),
          child: Column(
            spacing: 2,
            children: [
              Text(
                label,
                style: TextStyle(color: isToday ? AppColors.primary : AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w800, letterSpacing: 0.6),
              ),
              Text(
                _dayMonth(day),
                style: TextStyle(color: isToday ? AppColors.primary : AppColors.textPrimary, fontSize: 15, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        Expanded(
          child: occurrences.isEmpty
              ? Center(
                  child: Text(loading ? '' : '—', style: const TextStyle(color: AppColors.textMuted)),
                )
              : ListView(
                  padding: const .all(8),
                  children: [
                    for (final occurrence in occurrences)
                      Padding(
                        padding: const .only(bottom: 8),
                        child: _OccurrenceCard(occurrence: occurrence, showChurch: showChurch, onTap: onOpen == null ? null : () => onOpen!(occurrence)),
                      ),
                  ],
                ),
        ),
      ],
    ),
  );
}

/// Um evento na agenda: horário, nome, descrição (até 2 linhas; inteira ao passar o mouse) e tipo. Em destaque (estrela e cor) quando divide o horário com outro e tem a maior
/// prioridade; os outros do mesmo horário mostram com quem dividem.
class const _OccurrenceCard({required final EventOccurrence occurrence, required final bool showChurch, final VoidCallback? onTap}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final highlighted = occurrence.highlighted;
    final special = occurrence.type != EventType.service;
    final hours = occurrence.endTime == null ? occurrence.startTime : '${occurrence.startTime}–${occurrence.endTime}';
    return Material(
      color: highlighted ? AppColors.primarySubtle : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: highlighted ? AppColors.primary : AppColors.border, width: highlighted ? 1.5 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const .all(8),
          child: Column(
            crossAxisAlignment: .start,
            spacing: 3,
            children: [
              Row(
                spacing: 4,
                children: [
                  Text(
                    hours,
                    style: const TextStyle(color: AppColors.primary, fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  if (highlighted)
                    const Tooltip(
                      message: 'Em destaque neste horário',
                      child: Icon(Icons.star, size: 16, color: AppColors.warning),
                    ),
                ],
              ),
              Text(
                occurrence.name,
                maxLines: 2,
                overflow: .ellipsis,
                style: const TextStyle(color: AppColors.textPrimary, fontSize: 13, fontWeight: FontWeight.w700, height: 1.25),
              ),
              if (occurrence.description case final description?)
                Tooltip(
                  message: description,
                  child: Text(
                    description,
                    maxLines: 2,
                    overflow: .ellipsis,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5, height: 1.3),
                  ),
                ),
              if (special)
                Text(
                  occurrence.type.label,
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
              if (occurrence.together.isNotEmpty)
                Text(
                  highlighted ? 'Também: ${occurrence.together.join(', ')}' : 'Junto com: ${occurrence.together.join(', ')}',
                  maxLines: 2,
                  overflow: .ellipsis,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
              if (showChurch)
                Text(
                  occurrence.churchName,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 11),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Os eventos cadastrados: nome, tipo, quando, próxima data, prioridade e (Secretaria/Administrador) editar e encerrar.
class const _EventList({
  required final EventsViewModel viewModel,
  required final ValueChanged<ChurchEventItem> onEdit,
  required final ValueChanged<ChurchEventItem> onToggleActive,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final load = viewModel.loadEvents;
    if (load.result case Error(:final error)) {
      return _LoadError(message: ErrorMessages.of(error), onRetry: load.execute);
    }
    if (load.running && viewModel.events.isEmpty) return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    if (viewModel.events.isEmpty) {
      return const Center(
        child: Text('Nenhum evento cadastrado.', style: TextStyle(color: AppColors.textSecondary)),
      );
    }
    return ListView.separated(
      itemCount: viewModel.events.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final event = viewModel.events[index];
        return _EventRow(
          event: event,
          showChurch: viewModel.showChurch,
          canManage: viewModel.canManage,
          onEdit: () => onEdit(event),
          onToggleActive: () => onToggleActive(event),
        );
      },
    );
  }
}

/// Uma linha da lista de eventos cadastrados.
class const _EventRow({
  required final ChurchEventItem event,
  required final bool showChurch,
  required final bool canManage,
  required final VoidCallback onEdit,
  required final VoidCallback onToggleActive,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final muted = !event.active;
    final details = [
      event.type.label,
      if (event.priority > 0) 'Prioridade ${EventPriority.label(event.priority)}',
      if (showChurch) event.churchName,
      if (!event.active) 'Encerrado' else if (event.nextDate case final next?) 'Próxima: ${_date(next)}' else 'Sem próximas datas',
    ].join('  ·  ');
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 16, vertical: 12),
        child: Row(
          spacing: 14,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: muted ? AppColors.surfaceSubtle : AppColors.primarySubtle,
              child: Icon(
                event.recurrence == EventRecurrence.none ? Icons.event_outlined : Icons.event_repeat_outlined,
                size: 18,
                color: muted ? AppColors.textMuted : AppColors.primary,
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 2,
                children: [
                  Text(
                    event.name,
                    style: TextStyle(fontWeight: FontWeight.w700, color: muted ? AppColors.textSecondary : AppColors.textPrimary),
                  ),
                  Text(event.schedule, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13)),
                  Text(details, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            if (event.instagramUrl case final link?) _LinkButton(icon: Icons.photo_camera_outlined, label: 'Instagram', link: link),
            if (event.facebookUrl case final link?) _LinkButton(icon: Icons.facebook, label: 'Facebook', link: link),
            if (canManage) ...[
              OutlinedButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('Editar')),
              OutlinedButton.icon(
                style: event.active ? OutlinedButton.styleFrom(foregroundColor: AppColors.error) : null,
                onPressed: onToggleActive,
                icon: Icon(event.active ? Icons.event_busy_outlined : Icons.restore, size: 18),
                label: Text(event.active ? 'Encerrar' : 'Reativar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Link da postagem (Instagram ou Facebook): clicar copia o link.
class const _LinkButton({required final IconData icon, required final String label, required final String link}) extends StatelessWidget {
  Future<void> _copy(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: link));
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Link da postagem no $label copiado.')));
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Postagem no $label (clique para copiar o link): $link',
    onPressed: () => _copy(context),
    icon: Icon(icon, size: 20, color: AppColors.primary),
  );
}

class const _LoadError({required final String message, required final VoidCallback onRetry}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: .min,
      spacing: 12,
      children: [
        const Icon(Icons.cloud_off_outlined, size: 40, color: AppColors.textMuted),
        Text(
          message,
          textAlign: .center,
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        FilledButton.tonal(onPressed: onRetry, child: const Text('Tentar de novo')),
      ],
    ),
  );
}
