import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/members/credentials/credentials_viewmodel.dart';
import 'package:echurch_desktop/ui/members/credentials/widgets/credentials_table.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class const CredentialsBindings({super.key, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => CredentialsViewModel(repository: context.read(), documents: context.read(), churchContext: context.read()).initialized(),
    builder: (context, child) => screenBuilder(context),
  );
}

/// Credenciais (carteirinhas) de membro, em Relatórios & Documentos > Credenciais, no mesmo padrão das outras
/// listas: cabeçalho, barra (abas à esquerda; igreja, imprimir e busca à direita), tabela e rodapé com a contagem.
/// O PDF é gravado em Documentos\eChurch\Credenciais e aberto no leitor.
class const CredentialsScreen({super.key, required final CredentialsViewModel viewModel}) extends StatelessWidget {
  Future<void> _print(BuildContext context) async {
    await viewModel.print.execute();
    final result = viewModel.print.result;
    viewModel.print.clearResult();
    if (!context.mounted) return;
    final message = switch (result) {
      Ok(:final value) when value.isNotEmpty => 'Credenciais geradas e marcadas como impressas. Arquivo: $value',
      Error(:final error) => ErrorMessages.of(error),
      _ => null,
    };
    if (message != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 6)));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const .symmetric(horizontal: 28, vertical: 24),
      child: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load, viewModel.print]),
        builder: (context, _) => Column(
          crossAxisAlignment: .stretch,
          spacing: 16,
          children: [
            _Header(viewModel: viewModel),
            _Toolbar(viewModel: viewModel, onPrint: () => _print(context)),
            if (viewModel.blockedCount > 0) _BlockedNotice(count: viewModel.blockedCount),
            Expanded(child: _Content(viewModel: viewModel)),
            _Footer(viewModel: viewModel),
          ],
        ),
      ),
    );
  }
}

class const _Header({required final CredentialsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final church = viewModel.churchId == null ? ' — todas as igrejas' : (viewModel.churchName == null ? '' : ' — ${viewModel.churchName}');
    return Column(
      crossAxisAlignment: .start,
      spacing: 4,
      children: [
        const Text(
          'Credenciais',
          style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
        ),
        Text(
          'Marque os membros e imprima as carteirinhas (elas ficam como impressas). Para reimprimir, use "Todas"$church.',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
        ),
      ],
    );
  }
}

class const _Toolbar({required final CredentialsViewModel viewModel, required final VoidCallback onPrint}) extends StatelessWidget {
  /// Abaixo desta largura, os filtros vão para uma segunda linha.
  static const twoLinesBelow = 1000.0;

  static OutlineInputBorder get _border => OutlineInputBorder(
    borderRadius: BorderRadius.circular(8),
    borderSide: const BorderSide(color: AppColors.border),
  );

  @override
  Widget build(BuildContext context) {
    final selected = viewModel.selected.length;
    final tabs = SegmentedButton<CredentialTab>(
      showSelectedIcon: false,
      segments: const [
        ButtonSegment(value: CredentialTab.pending, label: Text('Pendentes')),
        ButtonSegment(value: CredentialTab.all, label: Text('Todas')),
      ],
      selected: {viewModel.tab},
      onSelectionChanged: (selection) => viewModel.setTab(selection.first),
    );
    // Filtros à direita; sem espaço, a busca encolhe.
    final filters = Row(
      mainAxisAlignment: .end,
      spacing: 8,
      children: [
        if (viewModel.canFilterChurch)
          SizedBox(
            width: 220,
            child: DropdownButtonFormField<int?>(
              key: ValueKey('credentials-church-${viewModel.churchId ?? 'todas'}'),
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
        if (selected > 0)
          FilledButton.tonalIcon(
            onPressed: viewModel.canPrint ? onPrint : null,
            icon: viewModel.print.running ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.print_outlined, size: 18),
            label: Text(selected == 1 ? 'Imprimir 1 credencial' : 'Imprimir $selected credenciais'),
          ),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: TextFormField(
              initialValue: viewModel.search,
              onChanged: viewModel.setSearch,
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Buscar pelo nome',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: AppColors.surface,
                border: _border,
                enabledBorder: _border,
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

/// Quantos não podem ser impressos (o motivo fica na coluna Situação).
class const _BlockedNotice({required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const .symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: AppColors.warningBg, borderRadius: BorderRadius.circular(8)),
    child: Row(
      spacing: 8,
      children: [
        const Icon(Icons.warning_amber_outlined, size: 18, color: AppColors.warning),
        Expanded(
          child: Text(
            count == 1 ? '1 membro não pode ter a credencial impressa: o motivo aparece na coluna Situação. Corrija o cadastro e volte aqui.' : '$count membros não podem ter a credencial impressa: o motivo aparece na coluna Situação. Corrija o cadastro e volte aqui.',
            style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
          ),
        ),
      ],
    ),
  );
}

class const _Content({required final CredentialsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final load = viewModel.load;
    if (load.running && viewModel.rows.isEmpty) {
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
    return CredentialsTableWidget(
      rows: viewModel.rows,
      selected: viewModel.selected,
      allSelection: viewModel.allSelection,
      onSelectAll: viewModel.toggleAll,
      onSelect: viewModel.toggle,
      emptyMessage: viewModel.tab == CredentialTab.pending ? 'Nenhuma credencial pendente.' : 'Nenhum membro encontrado.',
    );
  }
}

/// Contagem, no lugar do paginador das outras listas (aqui a lista vem inteira).
class const _Footer({required final CredentialsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final rows = viewModel.rows;
    final printable = rows.where((row) => row.canPrint).length;
    final text = rows.isEmpty ? 'Nenhum membro' : '${rows.length == 1 ? '1 membro' : '${rows.length} membros'}  ·  ${printable == 1 ? '1 pode ser impressa' : '$printable podem ser impressas'}';
    return Row(
      mainAxisAlignment: .end,
      children: [Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))],
    );
  }
}
