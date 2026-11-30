import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/domain/models/member/credential.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/members/credentials/credentials_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class const CredentialsBindings({super.key, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => CredentialsViewModel(repository: context.read(), documents: context.read(), churchContext: context.read()).initialized(),
    builder: (context, child) => screenBuilder(context),
  );
}

/// Credenciais (carteirinhas) de membro, em Relatórios & Documentos > Credenciais: pendentes ou todas (reimprimir),
/// busca, marcar e "Imprimir". O PDF é gravado em Documentos\eChurch\Credenciais e aberto no leitor.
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
        builder: (context, _) {
          return Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              Row(
                crossAxisAlignment: .end,
                spacing: 8,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      spacing: 4,
                      children: [
                        const Text(
                          'Credenciais',
                          style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                        ),
                        Text(
                          'Carteirinhas dos membros: marque e clique em Imprimir (eles ficam como impressos). Para reimprimir, use "Todas".',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: viewModel.canPrint ? () => _print(context) : null,
                    icon: viewModel.print.running ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnPrimary)) : const Icon(Icons.print_outlined, size: 18),
                    label: Text(viewModel.selected.isEmpty ? 'Imprimir' : 'Imprimir (${viewModel.selected.length})'),
                  ),
                ],
              ),
              Row(
                spacing: 12,
                children: [
                  SegmentedButton<CredentialTab>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: CredentialTab.pending, label: Text('Pendentes')),
                      ButtonSegment(value: CredentialTab.all, label: Text('Todas')),
                    ],
                    selected: {viewModel.tab},
                    onSelectionChanged: (selection) => viewModel.setTab(selection.first),
                  ),
                  if (viewModel.canFilterChurch)
                    SizedBox(
                      width: 240,
                      child: DropdownButtonFormField<int?>(
                        key: const ValueKey('credentials-church'),
                        initialValue: viewModel.churchId,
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
                        onChanged: viewModel.setChurch,
                      ),
                    ),
                  SizedBox(
                    width: 300,
                    child: TextFormField(
                      initialValue: viewModel.search,
                      onChanged: viewModel.setSearch,
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: 'Buscar pelo nome',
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
                  const Spacer(),
                  IconButton(tooltip: 'Atualizar lista', onPressed: viewModel.load.running ? null : viewModel.load.execute, icon: const Icon(Icons.refresh)),
                ],
              ),
              if (viewModel.blockedCount > 0)
                Container(
                  padding: const .symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(color: AppColors.warningBg, borderRadius: BorderRadius.circular(8)),
                  child: Row(
                    spacing: 8,
                    children: [
                      const Icon(Icons.warning_amber_outlined, size: 18, color: AppColors.warning),
                      Expanded(
                        child: Text(
                          viewModel.blockedCount == 1 ? '1 membro não pode ter a credencial impressa: o motivo aparece na linha dele. Corrija o cadastro e volte aqui.' : '${viewModel.blockedCount} membros não podem ter a credencial impressa: o motivo aparece na linha de cada um. Corrija o cadastro e volte aqui.',
                          style: const TextStyle(color: AppColors.textPrimary, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(child: _List(viewModel: viewModel)),
            ],
          );
        },
      ),
    );
  }
}

class const _List({required final CredentialsViewModel viewModel}) extends StatelessWidget {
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
    final rows = viewModel.rows;
    if (rows.isEmpty) {
      return Center(
        child: Text(
          viewModel.tab == CredentialTab.pending ? 'Nenhuma credencial pendente.' : 'Nenhum membro encontrado.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
      );
    }
    // Material (e não Container com cor): as linhas desenham o destaque do clique nele.
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Column(
        children: [
          CheckboxListTile(
            key: const ValueKey('credentials-select-all'),
            value: viewModel.allSelected,
            onChanged: (value) => viewModel.toggleAll(value ?? false),
            controlAffinity: .leading,
            dense: true,
            title: Text(
              'Marcar todas as que podem ser impressas (${rows.where((row) => row.canPrint).length})',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              itemCount: rows.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, index) => _Row(row: rows[index], viewModel: viewModel),
            ),
          ),
        ],
      ),
    );
  }
}

class const _Row({required final CredentialRow row, required final CredentialsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CheckboxListTile(
      value: viewModel.selected.contains(row.id),
      onChanged: row.canPrint ? (value) => viewModel.toggle(row, value ?? false) : null,
      controlAffinity: .leading,
      dense: true,
      title: Text(
        row.name,
        style: TextStyle(color: row.canPrint ? AppColors.textPrimary : AppColors.textSecondary, fontWeight: FontWeight.w600),
      ),
      subtitle: Text([row.roleName, if (viewModel.showChurch) row.churchName].where((part) => part.isNotEmpty).join('  ·  '), style: const TextStyle(fontSize: 12)),
      secondary: row.canPrint
          ? _Tag(row.printed ? 'Impressa' : 'Pendente', color: row.printed ? AppColors.success : AppColors.textSecondary)
          : Row(
              mainAxisSize: .min,
              spacing: 6,
              children: [
                const Icon(Icons.warning_amber_outlined, size: 16, color: AppColors.warning),
                Text(
                  row.problems.join(', '),
                  style: const TextStyle(color: AppColors.warning, fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
              ],
            ),
    );
  }
}

class const _Tag(final String text, {required final Color color}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const .symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700),
    ),
  );
}
