import 'dart:math' as math;

import 'package:echurch_desktop/domain/models/member/credential.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Tabela das credenciais, no mesmo padrão das outras listas (cabeçalho fixo, linhas rolando, caixa de seleção).
/// Quem não pode ser impresso fica sem caixa e com o motivo na coluna Situação.
class const CredentialsTableWidget({
  super.key,
  required final List<CredentialRow> rows,
  required final Set<int> selected,

  /// Seleção de todas as que podem ser impressas: true, false ou nulo (algumas).
  required final bool? allSelection,
  required final ValueChanged<bool> onSelectAll,
  required final void Function(CredentialRow row, bool selected) onSelect,
  required final String emptyMessage,
}) extends StatelessWidget {
  static const _minWidth = 900.0;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return Center(
        child: Text(emptyMessage, style: const TextStyle(color: AppColors.textSecondary)),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: .antiAlias,
      child: LayoutBuilder(
        // Cabeçalho fixo: uma tabela só com os títulos e outra com as linhas, com as mesmas colunas.
        builder: (context, constraints) => SingleChildScrollView(
          scrollDirection: .horizontal,
          child: SizedBox(
            width: math.max(constraints.maxWidth, _minWidth),
            height: constraints.maxHeight,
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                _table(header: true),
                Expanded(child: SingleChildScrollView(child: _table(header: false))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  DataTable _table({required bool header}) {
    final hasPrintable = rows.any((row) => row.canPrint);
    return DataTable(
      columnSpacing: 24,
      showCheckboxColumn: false,
      headingRowHeight: header ? 56 : 0,
      headingRowColor: header ? const WidgetStatePropertyAll(AppColors.surfaceSubtle) : null,
      headingTextStyle: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w700),
      columns: [
        DataColumn(
          columnWidth: const FixedColumnWidth(84),
          label: header && hasPrintable
              ? Tooltip(
                  message: 'Marcar todas as que podem ser impressas',
                  child: Checkbox(
                    key: const ValueKey('credentials-select-all'),
                    tristate: true,
                    value: allSelection,
                    onChanged: (_) => onSelectAll(allSelection != true),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        DataColumn(label: _heading('Nome'), columnWidth: const FlexColumnWidth(3)),
        DataColumn(label: _heading('Cargo'), columnWidth: const FlexColumnWidth(2)),
        DataColumn(label: _heading('Igreja'), columnWidth: const FlexColumnWidth(2)),
        DataColumn(label: _heading('Situação'), columnWidth: const FlexColumnWidth(2)),
      ],
      rows: header
          ? const []
          : [
              for (final row in rows)
                DataRow(
                  cells: [
                    DataCell(
                      row.canPrint ? Checkbox(value: selected.contains(row.id), onChanged: (value) => onSelect(row, value ?? false)) : const SizedBox.shrink(),
                    ),
                    DataCell(_Text(row.name, bold: true, muted: !row.canPrint)),
                    DataCell(_Text(row.roleName, muted: true)),
                    DataCell(_Text(row.churchName.isEmpty ? '—' : row.churchName, muted: true)),
                    DataCell(_Status(row: row)),
                  ],
                ),
            ],
    );
  }
}

/// Impressa, pendente ou o motivo de não poder imprimir.
class const _Status({required final CredentialRow row}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (!row.canPrint) {
      return Row(
        mainAxisSize: .min,
        spacing: 6,
        children: [
          const Icon(Icons.warning_amber_outlined, size: 16, color: AppColors.warning),
          Flexible(
            child: Text(
              row.problems.join(', '),
              maxLines: 1,
              overflow: .ellipsis,
              style: const TextStyle(color: AppColors.warning, fontSize: 12.5, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      );
    }
    final (label, color, background) = row.printed ? ('Impressa', AppColors.info, AppColors.infoBg) : ('Pendente', AppColors.prayerIcon, AppColors.prayerBg);
    return Container(
      padding: const .symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(6)),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Uma linha, cortada com "…".
class const _Text(final String text, {final bool bold = false, final bool muted = false}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    overflow: .ellipsis,
    style: TextStyle(fontWeight: bold ? FontWeight.w600 : null, color: muted ? AppColors.textSecondary : AppColors.textPrimary),
  );
}

/// Título da coluna: corta com "…" se a coluna ficar estreita.
Widget _heading(String text) => Flexible(
  child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis),
);
