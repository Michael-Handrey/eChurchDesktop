import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/prayer/prayer_request.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/prayer_requests/prayer_requests_viewmodel.dart';
import 'package:echurch_desktop/ui/core/share/confirm_dialog.dart';
import 'package:echurch_desktop/ui/prayer_requests/widgets/prayer_request_details_dialog.dart';
import 'package:echurch_desktop/ui/prayer_requests/widgets/prayer_request_form_dialog.dart';
import 'package:echurch_desktop/ui/prayer_requests/widgets/prayer_requests_table.dart';
import 'package:echurch_desktop/ui/prayer_requests/widgets/reject_prayer_request_dialog.dart';
import 'package:material_ui/material_ui.dart';

/// Pedidos de oração da igreja em uso (na Sede, também os sem igreja enviados pela comunidade):
/// registrar, acompanhar e — conforme o que a API permite a cada um — marcar no vaso (um, vários
/// ou todos), editar, rejeitar, excluir da lista, voltar para novo e restaurar. A impressão para o
/// vaso virá com os relatórios (ROADMAP).
class const PrayerRequestsScreen({super.key, required final PrayerRequestsViewModel viewModel}) extends StatelessWidget {
  static void _show(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  static String _count(int count) => count == 1 ? '1 pedido' : '$count pedidos';

  Future<void> _create(BuildContext context) async {
    final saved = await PrayerRequestFormDialog.show(context, viewModel: viewModel);
    if ((saved ?? false) && context.mounted) _show(context, 'Pedido de oração registrado.');
  }

  Future<void> _action(BuildContext context, PrayerRequest request, PrayerRequestAction action) async {
    switch (action) {
      case PrayerRequestAction.edit:
        final saved = await PrayerRequestFormDialog.show(context, viewModel: viewModel, request: request);
        if ((saved ?? false) && context.mounted) _show(context, 'Pedido de oração atualizado.');
      case PrayerRequestAction.reject:
        final rejected = await RejectPrayerRequestDialog.show(context, viewModel: viewModel, request: request);
        if ((rejected ?? false) && context.mounted) _show(context, 'Pedido de oração rejeitado.');
      case PrayerRequestAction.inVase:
        viewModel.toggleSelection(request, true);
      case PrayerRequestAction.backToNew || PrayerRequestAction.exclude || PrayerRequestAction.restore:
        final (icon, color, title, message, confirm, done) = switch (action) {
          PrayerRequestAction.exclude => (
            Icons.delete_outline,
            AppColors.error,
            'Excluir o pedido da lista?',
            'O pedido de ${request.requesterName} sai da lista, mas continua guardado: só o administrador vê os excluídos e pode restaurá-los.',
            'Excluir',
            'Pedido excluído da lista.',
          ),
          PrayerRequestAction.restore => (
            Icons.restore,
            AppColors.primary,
            'Restaurar o pedido?',
            'O pedido de ${request.requesterName} volta para a lista, como rejeitado.',
            'Restaurar',
            'Pedido restaurado.',
          ),
          _ => (
            Icons.undo,
            AppColors.primary,
            'Voltar o pedido para novo?',
            request.status == PrayerRequestStatus.inVase ? 'Tira do Vaso de Oração o pedido de ${request.requesterName} (por exemplo, enviado por engano).' : 'Desfaz a rejeição do pedido de ${request.requesterName}.',
            'Voltar para novo',
            'Pedido voltou para novo.',
          ),
        };
        if (!await ConfirmDialog.show(context, icon: icon, color: color, title: title, message: message, confirmLabel: confirm)) return;
        await viewModel.quickAction.execute((request: request, action: action));
        final result = viewModel.quickAction.result;
        viewModel.quickAction.clearResult();
        if (context.mounted) {
          _show(context, switch (result) {
            Error(:final error) => ErrorMessages.of(error),
            _ => done,
          });
        }
    }
  }

  Future<void> _markSelected(BuildContext context) async {
    await viewModel.markInVase.execute();
    if (context.mounted) _afterVase(context, viewModel.markInVase.result);
    viewModel.markInVase.clearResult();
  }

  Future<void> _markAll(BuildContext context) async {
    final count = viewModel.newCount;
    final where = viewModel.allChurches
        ? 'todas as igrejas (inclusive os sem igreja)'
        : viewModel.isHeadquarters
        ? '${viewModel.churchName ?? 'Sede'} (inclusive os sem igreja)'
        : (viewModel.churchName ?? 'igreja');
    final confirmed = await ConfirmDialog.show(
      context,
      icon: Icons.inventory_2_outlined,
      title: 'Enviar todos ao Vaso de Oração?',
      message: 'Os ${_count(count)} novos de $where vão para o Vaso de Oração e a lista abre para imprimir. Depois disso, só o administrador pode desfazer.',
      confirmLabel: 'Enviar todos',
    );
    if (!confirmed || !context.mounted) return;
    await viewModel.markAllInVase.execute();
    if (!context.mounted) return;
    _afterVase(context, viewModel.markAllInVase.result);
    viewModel.markAllInVase.clearResult();
  }

  static String _sent(int count) => count == 1 ? '1 pedido enviado' : '$count pedidos enviados';

  void _afterVase(BuildContext context, Result<VaseOutcome>? result) {
    _show(context, switch (result) {
      Ok<VaseOutcome>(:final value) => switch (value.printed) {
        Error(:final error) => '${_sent(value.count)} ao Vaso de Oração, mas a lista não foi gerada: ${ErrorMessages.of(error)} Para imprimir, use a aba "Vaso de Oração".',
        _ => '${_sent(value.count)} ao Vaso de Oração. A lista está aberta para imprimir.',
      },
      Error(:final error) => ErrorMessages.of(error),
      null => '',
    });
  }

  Future<void> _printSelected(BuildContext context) async {
    await viewModel.printSelected.execute();
    if (!context.mounted) return;
    _show(context, switch (viewModel.printSelected.result) {
      Ok(:final value) => 'Lista do Vaso de Oração aberta para imprimir. Arquivo: $value',
      Error(:final error) => ErrorMessages.of(error),
      null => '',
    });
    viewModel.printSelected.clearResult();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const .symmetric(horizontal: 28, vertical: 24),
      child: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load, viewModel.markInVase, viewModel.markAllInVase, viewModel.printSelected]),
        builder: (context, _) => Column(
          crossAxisAlignment: .stretch,
          spacing: 16,
          children: [
            _Header(viewModel: viewModel, onCreate: () => _create(context)),
            _Toolbar(viewModel: viewModel, onMarkSelected: () => _markSelected(context), onMarkAll: () => _markAll(context), onPrintSelected: () => _printSelected(context)),
            Expanded(
              child: _Content(viewModel: viewModel, onAction: (request, action) => _action(context, request, action)),
            ),
            _Pager(viewModel: viewModel),
          ],
        ),
      ),
    );
  }
}

class const _Header({required final PrayerRequestsViewModel viewModel, required final VoidCallback onCreate}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final church = viewModel.churchName == null ? (viewModel.allChurches ? ' — todas as igrejas' : '') : ' — ${viewModel.churchName}';
    return Row(
      crossAxisAlignment: .end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: .start,
            spacing: 4,
            children: [
              const Text(
                'Pedidos de Oração',
                style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
              ),
              Text(
                viewModel.canManage ? 'Registre os pedidos e envie ao Vaso de Oração$church.' : 'Registre pedidos de oração e acompanhe os que você registrou.',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
              ),
            ],
          ),
        ),
        FilledButton.icon(onPressed: onCreate, icon: const Icon(Icons.add, size: 18), label: const Text('Novo pedido')),
      ],
    );
  }
}

class const _Toolbar({
  required final PrayerRequestsViewModel viewModel,
  required final VoidCallback onMarkSelected,
  required final VoidCallback onMarkAll,
  required final VoidCallback onPrintSelected,
}) extends StatelessWidget {
  /// Abaixo desta largura, os filtros vão para uma segunda linha.
  static const twoLinesBelow = 1000.0;

  @override
  Widget build(BuildContext context) {
    final selected = viewModel.selectedIds.length;
    final busy = viewModel.markInVase.running || viewModel.markAllInVase.running || viewModel.printSelected.running;

    final tabs = SegmentedButton<PrayerRequestTab>(
      showSelectedIcon: false,
      segments: [for (final tab in viewModel.tabs) ButtonSegment(value: tab, label: Text(PrayerRequestsViewModel.tabLabel(tab)))],
      selected: {viewModel.tab},
      onSelectionChanged: (selection) => viewModel.setTab(selection.first),
    );
    // Filtros à direita; sem espaço, a busca encolhe.
    final filters = Row(
      mainAxisAlignment: .end,
      spacing: 8,
      children: [
        if (viewModel.canSeeAllChurches)
          SizedBox(
            width: 220,
            child: DropdownButtonFormField<int?>(
              key: ValueKey('prayer-church-${viewModel.churchFilter ?? 'todas'}'),
              initialValue: viewModel.churchFilter,
              isExpanded: true,
              decoration: InputDecoration(
                isDense: true,
                filled: true,
                fillColor: AppColors.surface,
                prefixIcon: const Icon(Icons.church_outlined, size: 20),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
              items: [
                const DropdownMenuItem<int?>(value: null, child: Text('Todas as igrejas')),
                for (final church in viewModel.churches)
                  DropdownMenuItem<int?>(
                    value: church.id,
                    child: Text(church.name, overflow: .ellipsis),
                  ),
              ],
              onChanged: viewModel.setChurchFilter,
            ),
          ),
        if (viewModel.selectingToPrint)
          FilledButton.tonalIcon(
            onPressed: busy ? null : onPrintSelected,
            icon: const Icon(Icons.print_outlined, size: 18),
            label: Text('Imprimir a lista de novo ($selected)'),
          )
        else if (selected > 0)
          FilledButton.tonalIcon(
            onPressed: busy ? null : onMarkSelected,
            icon: const Icon(Icons.inventory_2_outlined, size: 18),
            label: Text('Enviar $selected ao Vaso de Oração'),
          )
        else if (viewModel.canMarkAll)
          OutlinedButton.icon(
            onPressed: busy ? null : onMarkAll,
            icon: const Icon(Icons.inventory_2_outlined, size: 18),
            label: Text('Enviar todos ao Vaso de Oração (${viewModel.newCount})'),
          ),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            // A busca continua no viewmodel: ao voltar do formulário (ou de outra aba), o campo começa com ela.
            child: TextFormField(
              initialValue: viewModel.text,
              onChanged: viewModel.setText,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Buscar por nome ou pedido',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
              ),
            ),
          ),
        ),
      ],
    );
    final refresh = IconButton(tooltip: 'Atualizar lista', onPressed: viewModel.load.running ? null : viewModel.load.execute, icon: const Icon(Icons.refresh));

    // Tela estreita: abas e atualizar em cima, filtros embaixo.
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= twoLinesBelow
          ? Row(
              spacing: 8,
              children: [
                tabs,
                Expanded(child: filters),
                refresh,
              ],
            )
          : Column(
              crossAxisAlignment: .stretch,
              spacing: 12,
              children: [
                Row(
                  children: [
                    Flexible(child: tabs),
                    const Spacer(),
                    refresh,
                  ],
                ),
                filters,
              ],
            ),
    );
  }
}

class const _Content({required final PrayerRequestsViewModel viewModel, required final void Function(PrayerRequest request, PrayerRequestAction action) onAction}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final load = viewModel.load;
    if (load.running && viewModel.page.items.isEmpty) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (load.result case Error(:final error)) {
      return Center(
        child: Column(
          mainAxisSize: .min,
          spacing: 12,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 40, color: AppColors.textMuted),
            Text(
              ErrorMessages.of(error),
              textAlign: .center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
            FilledButton.tonal(onPressed: load.execute, child: const Text('Tentar de novo')),
          ],
        ),
      );
    }
    return PrayerRequestsTableWidget(
      rows: viewModel.rows,
      canManage: viewModel.canManage,
      showChurch: viewModel.showChurchColumn,
      pageSelection: viewModel.pageSelection,
      hasSelectable: viewModel.hasSelectable,
      onSelectPage: viewModel.togglePageSelection,
      onOpen: (request) => PrayerRequestDetailsDialog.show(context, request),
      onSelect: viewModel.toggleSelection,
      onAction: onAction,
    );
  }
}

class const _Pager({required final PrayerRequestsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: .end,
      spacing: 4,
      children: [
        Text(viewModel.rangeLabel, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        const SizedBox(width: 8),
        IconButton(tooltip: 'Página anterior', onPressed: viewModel.hasPrevious ? viewModel.previousPage : null, icon: const Icon(Icons.chevron_left)),
        IconButton(tooltip: 'Próxima página', onPressed: viewModel.hasNext ? viewModel.nextPage : null, icon: const Icon(Icons.chevron_right)),
      ],
    );
  }
}
