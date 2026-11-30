import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/reports/report_catalog.dart';
import 'package:echurch_desktop/ui/reports/reports_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class const ReportsBindings({super.key, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => ReportsViewModel(reports: context.read(), ministryRepository: context.read(), documents: context.read(), churchContext: context.read()).initialized(),
    builder: (context, child) => screenBuilder(context),
  );
}

/// Relatórios & Documentos > Relatórios: lista dos relatórios à esquerda (por assunto, com busca) e, à direita,
/// o escolhido com os filtros e "Gerar PDF". O PDF é gravado em Documentos\eChurch\Relatórios e aberto no leitor.
class const ReportsScreen({super.key, required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const .symmetric(horizontal: 28, vertical: 24),
      child: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.loadMinistries, viewModel.generate]),
        builder: (context, _) => Column(
          crossAxisAlignment: .stretch,
          spacing: 16,
          children: [
            const Column(
              crossAxisAlignment: .start,
              spacing: 4,
              children: [
                Text(
                  'Relatórios',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                ),
                Text(
                  'Escolha o relatório na lista, ajuste os filtros e gere o PDF. Ele fica em Documentos\\eChurch\\Relatórios.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
                ),
              ],
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: .stretch,
                spacing: 16,
                children: [
                  SizedBox(width: 280, child: _ReportList(viewModel: viewModel)),
                  Expanded(child: _ReportPanel(viewModel: viewModel)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

BoxDecoration get _cardDecoration => BoxDecoration(
  color: AppColors.surface,
  borderRadius: BorderRadius.circular(12),
  border: Border.all(color: AppColors.border),
);

OutlineInputBorder get _border => OutlineInputBorder(
  borderRadius: BorderRadius.circular(8),
  borderSide: const BorderSide(color: AppColors.border),
);

InputDecoration _decoration(String? label, IconData icon, {String? hint}) => InputDecoration(
  labelText: label,
  hintText: hint,
  isDense: true,
  filled: true,
  fillColor: AppColors.surface,
  prefixIcon: Icon(icon, size: 20),
  border: _border,
  enabledBorder: _border,
);

/// A lista da esquerda: busca e os relatórios por assunto.
class const _ReportList({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final groups = viewModel.groups;
    // Material (não Container colorido): o ListTile precisa dele para pintar o fundo do escolhido.
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: .antiAlias,
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          Padding(
            padding: const .all(12),
            child: TextFormField(
              key: const ValueKey('reports-search'),
              initialValue: viewModel.search,
              onChanged: viewModel.setSearch,
              decoration: _decoration(null, Icons.search, hint: 'Buscar relatório'),
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Expanded(
            child: groups.isEmpty
                ? const Center(
                    child: Text('Nenhum relatório encontrado.', style: TextStyle(color: AppColors.textSecondary)),
                  )
                : ListView(
                    padding: const .symmetric(vertical: 8),
                    children: [
                      for (final MapEntry(key: group, value: reports) in groups.entries) ...[
                        Padding(
                          padding: const .fromLTRB(16, 10, 16, 4),
                          child: Text(
                            group.toUpperCase(),
                            style: const TextStyle(color: AppColors.textMuted, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.6),
                          ),
                        ),
                        for (final report in reports)
                          Padding(
                            padding: const .symmetric(horizontal: 8, vertical: 1),
                            child: ListTile(
                              dense: true,
                              selected: report.id == viewModel.selected.id,
                              selectedTileColor: AppColors.surfaceSubtle,
                              selectedColor: AppColors.primary,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              leading: Icon(report.icon, size: 20),
                              title: Text(report.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                              onTap: () => viewModel.select(report.id),
                            ),
                          ),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// O relatório escolhido: título, descrição, os filtros dele e "Gerar PDF".
class const _ReportPanel({required final ReportsViewModel viewModel}) extends StatelessWidget {
  Future<void> _generate(BuildContext context) async {
    await viewModel.generate.execute();
    final result = viewModel.generate.result;
    viewModel.generate.clearResult();
    if (!context.mounted) return;
    final message = switch (result) {
      Ok(:final value) => 'Relatório gerado. Arquivo: $value',
      Error(:final error) => ErrorMessages.of(error),
      null => null,
    };
    if (message != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 6)));
  }

  @override
  Widget build(BuildContext context) {
    final report = viewModel.selected;
    final running = viewModel.generate.running;
    return Container(
      decoration: _cardDecoration,
      padding: const .all(24),
      child: SingleChildScrollView(
        child: Align(
          alignment: .topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 16,
              children: [
                Row(
                  crossAxisAlignment: .start,
                  spacing: 12,
                  children: [
                    Container(
                      padding: const .all(10),
                      decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(10)),
                      child: Icon(report.icon, color: AppColors.primary),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: .start,
                        spacing: 4,
                        children: [
                          Text(
                            report.title,
                            style: const TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
                          ),
                          Text(report.description, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 8, color: AppColors.border),
                ...switch (report.id) {
                  ReportCatalog.ministries => _ministriesFilters(running),
                  _ => const <Widget>[],
                },
                Align(
                  alignment: .centerRight,
                  child: FilledButton.icon(
                    onPressed: running ? null : () => _generate(context),
                    icon: running ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.picture_as_pdf_outlined, size: 18),
                    label: const Text('Gerar PDF'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Ministérios: igreja (com mais de uma) e ministério.
  List<Widget> _ministriesFilters(bool running) {
    final ministriesError = switch (viewModel.loadMinistries.result) {
      Error(:final error) => ErrorMessages.of(error),
      _ => null,
    };
    return [
      if (viewModel.canFilterChurch)
        DropdownButtonFormField<int?>(
          key: ValueKey('reports-church-${viewModel.churchId ?? 'todas'}'),
          initialValue: viewModel.churchId,
          isExpanded: true,
          decoration: _decoration('Igreja', Icons.church_outlined),
          items: [
            const DropdownMenuItem<int?>(value: null, child: Text('Todas as igrejas')),
            for (final church in viewModel.churches)
              DropdownMenuItem<int?>(
                value: church.id,
                child: Text(church.name, overflow: .ellipsis),
              ),
          ],
          onChanged: running ? null : viewModel.setChurch,
        ),
      DropdownButtonFormField<int?>(
        key: ValueKey('reports-ministry-${viewModel.churchId ?? 'todas'}-${viewModel.ministryId ?? 'todos'}-${viewModel.ministries.length}'),
        initialValue: viewModel.ministryId,
        isExpanded: true,
        decoration: _decoration('Ministério', Icons.diversity_3_outlined).copyWith(errorText: ministriesError, errorMaxLines: 2),
        items: [
          const DropdownMenuItem<int?>(value: null, child: Text('Todos os ministérios')),
          for (final ministry in viewModel.ministries)
            DropdownMenuItem<int?>(
              value: ministry.id,
              child: Text(
                [
                  '${ministry.type} — ${ministry.name}',
                  if (viewModel.showMinistryChurch && ministry.churchName != null) ministry.churchName!,
                ].join('  ·  '),
                overflow: .ellipsis,
              ),
            ),
        ],
        onChanged: running || viewModel.loadMinistries.running ? null : viewModel.setMinistry,
      ),
    ];
  }
}
