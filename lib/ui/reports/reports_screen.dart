import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/ui/core/share/app_date_picker.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/reports/report_catalog.dart';
import 'package:echurch_desktop/ui/reports/reports_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class const ReportsBindings({super.key, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => ReportsViewModel(
      reports: context.read(),
      ministryRepository: context.read(),
      memberRepository: context.read(),
      documents: context.read(),
      churchContext: context.read(),
      systemRules: context.read(),
    ).initialized(),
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
        listenable: Listenable.merge([viewModel, viewModel.loadMinistries, viewModel.loadRoles, viewModel.generate]),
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
                  'Escolha o relatório na lista, ajuste os filtros e gere o PDF. Ele fica na pasta dos documentos, em Relatórios.',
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
    // Material (não Container colorido): os itens com ListTile (ex.: Separar por ministério) pintam nele.
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: SingleChildScrollView(
        padding: const .all(24),
        child: Align(
          alignment: .topLeft,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 16,
              children: [
                _ReportHeader(report: report),
                const Divider(height: 8, color: AppColors.border),
                switch (report.id) {
                  ReportCatalog.ministries => _MinistriesFilters(viewModel: viewModel),
                  ReportCatalog.children => _ChildrenFilters(viewModel: viewModel),
                  ReportCatalog.birthdays => _BirthdayFilters(viewModel: viewModel),
                  ReportCatalog.members => _MembersFilters(viewModel: viewModel),
                  ReportCatalog.churchSummary => _ChurchSummaryFilters(viewModel: viewModel),
                  _ => const SizedBox.shrink(),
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
}

/// Ícone, título e descrição do relatório escolhido.
class const _ReportHeader({required final ReportDefinition report}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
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
            Text(
              report.description,
              maxLines: 1,
              overflow: .ellipsis,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    ],
  );
}

/// Ministérios: igreja (com mais de uma) e ministério.
class const _MinistriesFilters({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 16,
    children: [
      if (viewModel.canFilterChurch) _ChurchFilter(viewModel: viewModel),
      DropdownButtonFormField<int?>(
        key: ValueKey('reports-ministry-${viewModel.churchId ?? 'todas'}-${viewModel.ministryId ?? 'todos'}-${viewModel.ministries.length}'),
        initialValue: viewModel.ministryId,
        isExpanded: true,
        decoration: _decoration('Ministério', Icons.diversity_3_outlined).copyWith(errorText: _ministriesError(viewModel), errorMaxLines: 2),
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
        onChanged: viewModel.generate.running || viewModel.loadMinistries.running ? null : viewModel.setMinistry,
      ),
    ],
  );
}

/// Crianças e Adolescentes: igreja, faixa de idade e a data em que a idade é calculada.
class const _ChildrenFilters({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 16,
    children: [
      if (viewModel.canFilterChurch) _ChurchFilter(viewModel: viewModel),
      _AgeRangeField(viewModel: viewModel),
    ],
  );
}

/// Igreja (só com mais de uma no alcance); trocar recarrega os ministérios.
class const _ChurchFilter({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DropdownButtonFormField<int?>(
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
    onChanged: viewModel.generate.running ? null : viewModel.setChurch,
  );
}

/// "Data" (em que a idade é calculada): o campo abre o calendário do app.
class const _ReferenceDateField({required final ReportsViewModel viewModel}) extends StatelessWidget {
  static String _date(DateTime date) => '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

  Future<void> _pick(BuildContext context) async {
    final picked = await showAppDatePicker(context: context, initialDate: viewModel.referenceDate, firstDate: DateTime(2000), lastDate: DateTime(2100), helpText: 'Data');
    if (picked != null) viewModel.setReferenceDate(picked);
  }

  @override
  Widget build(BuildContext context) => InkWell(
    key: const ValueKey('reports-reference-date'),
    borderRadius: BorderRadius.circular(8),
    onTap: viewModel.generate.running ? null : () => _pick(context),
    child: InputDecorator(
      decoration: _decoration('Data', Icons.event_outlined),
      // Mesmo texto dos campos de idade ao lado (o padrão das listas de escolha).
      child: Text(
        _date(viewModel.referenceDate) + (viewModel.referenceIsToday ? ' (hoje)' : ''),
        maxLines: 1,
        overflow: .ellipsis,
        style: Theme.of(context).textTheme.titleMedium,
      ),
    ),
  );
}

/// Faixa de idade ("De" e "até", em anos completos na data), de 0 até a idade adulta menos 1, e a data ao lado.
class const _AgeRangeField({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final running = viewModel.generate.running;
    final ages = [for (var age = 0; age <= viewModel.maxChildAge; age++) age];
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: DropdownButtonFormField<int>(
            isExpanded: true,
            key: ValueKey('reports-min-age-${viewModel.minAge}'),
            initialValue: viewModel.minAge,
            decoration: _decoration('Idade de', Icons.child_care_outlined),
            items: [
              for (final age in ages) DropdownMenuItem(value: age, child: Text(age == 1 ? '1 ano' : '$age anos')),
            ],
            onChanged: running ? null : (age) => viewModel.setMinAge(age ?? 0),
          ),
        ),
        Expanded(
          child: DropdownButtonFormField<int>(
            isExpanded: true,
            key: ValueKey('reports-max-age-${viewModel.maxAge}'),
            initialValue: viewModel.maxAge,
            decoration: _decoration('até', Icons.arrow_forward),
            items: [
              for (final age in ages) DropdownMenuItem(value: age, child: Text(age == 1 ? '1 ano' : '$age anos')),
            ],
            onChanged: running ? null : (age) => viewModel.setMaxAge(age ?? viewModel.maxChildAge),
          ),
        ),
        Expanded(child: _ReferenceDateField(viewModel: viewModel)),
      ],
    );
  }
}

/// Aniversariantes: igreja e mês.
class const _BirthdayFilters({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 16,
    children: [
      if (viewModel.canFilterChurch) _ChurchFilter(viewModel: viewModel),
      _MonthField(viewModel: viewModel),
    ],
  );
}

/// O mês dos aniversariantes: os 12 a partir do atual ("Dezembro de 2026", "Janeiro de 2027"...).
class const _MonthField({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    String label(DateTime month) {
      final text = localizations.formatMonthYear(month);
      return text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);
    }

    // Metade da largura do campo Igreja.
    return Align(
      alignment: .centerLeft,
      child: FractionallySizedBox(
        widthFactor: 0.5,
        child: DropdownButtonFormField<DateTime>(
          key: ValueKey('reports-birthday-month-${viewModel.birthdayMonth}'),
          initialValue: viewModel.birthdayMonth,
          isExpanded: true,
          decoration: _decoration('Mês', Icons.cake_outlined),
          items: [
            for (final month in viewModel.birthdayMonths) DropdownMenuItem(value: month, child: Text(label(month))),
          ],
          onChanged: viewModel.generate.running ? null : (month) => viewModel.setBirthdayMonth(month ?? viewModel.birthdayMonth),
        ),
      ),
    );
  }
}

/// Membros: igreja, cargo (ou "Sem cargo"), ordem e situação (ativos, todos ou inativos).
class const _MembersFilters({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: .stretch,
    spacing: 16,
    children: [
      if (viewModel.canFilterChurch) _ChurchFilter(viewModel: viewModel),
      _RoleField(viewModel: viewModel),
      _OrderField(viewModel: viewModel),
      _SituationField(viewModel: viewModel),
    ],
  );
}

/// Cargo eclesiástico: todos, um cargo ou "Sem cargo".
class const _RoleField({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final error = switch (viewModel.loadRoles.result) {
      Error(:final error) => ErrorMessages.of(error),
      _ => null,
    };
    return DropdownButtonFormField<int?>(
      key: ValueKey('reports-role-${viewModel.roleId ?? 'todos'}-${viewModel.roles.length}'),
      initialValue: viewModel.roleId,
      isExpanded: true,
      decoration: _decoration('Cargo', Icons.badge_outlined).copyWith(errorText: error, errorMaxLines: 2),
      items: [
        const DropdownMenuItem<int?>(value: null, child: Text('Todos os cargos')),
        for (final role in viewModel.roles)
          DropdownMenuItem<int?>(
            value: role.id,
            child: Text(role.name, overflow: .ellipsis),
          ),
        const DropdownMenuItem<int?>(value: ReportsViewModel.withoutRole, child: Text('Sem cargo')),
      ],
      onChanged: viewModel.generate.running || viewModel.loadRoles.running ? null : viewModel.setRole,
    );
  }
}

/// Ordem do relatório Membros: alfabética ou por cargo (por nome dentro do cargo).
class const _OrderField({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      const SizedBox(
        width: 72,
        child: Text(
          'Ordem',
          style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
        ),
      ),
      SegmentedButton<bool>(
        key: const ValueKey('reports-order'),
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: false, icon: Icon(Icons.sort_by_alpha, size: 18), label: Text('Alfabética')),
          ButtonSegment(value: true, icon: Icon(Icons.badge_outlined, size: 18), label: Text('Por cargo')),
        ],
        selected: {viewModel.byRole},
        onSelectionChanged: viewModel.generate.running ? null : (selection) => viewModel.setByRole(selection.first),
      ),
    ],
  );
}

/// Situação do relatório Membros: só os ativos, todos ou só os inativos (no PDF, com o ícone de pessoa bloqueada).
class const _SituationField({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      const SizedBox(
        width: 72,
        child: Text(
          'Situação',
          style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w600),
        ),
      ),
      SegmentedButton<MemberSituation>(
        key: const ValueKey('reports-situation'),
        showSelectedIcon: false,
        segments: const [
          ButtonSegment(value: MemberSituation.active, icon: Icon(Icons.person_outline, size: 18), label: Text('Ativos')),
          ButtonSegment(value: MemberSituation.all, icon: Icon(Icons.people_outline, size: 18), label: Text('Todos')),
          ButtonSegment(value: MemberSituation.inactive, icon: Icon(Icons.person_off_outlined, size: 18), label: Text('Inativos')),
        ],
        selected: {viewModel.situation},
        onSelectionChanged: viewModel.generate.running ? null : (selection) => viewModel.setSituation(selection.first),
      ),
    ],
  );
}

/// Resumo da igreja: só a igreja ("Todas as igrejas": uma página cada e o total geral no fim).
class const _ChurchSummaryFilters({required final ReportsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => viewModel.canFilterChurch ? _ChurchFilter(viewModel: viewModel) : const Text('Resumo da sua igreja.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13));
}

/// Erro ao carregar os ministérios (aparece no campo Ministério).
String? _ministriesError(ReportsViewModel viewModel) => switch (viewModel.loadMinistries.result) {
  Error(:final error) => ErrorMessages.of(error),
  _ => null,
};
