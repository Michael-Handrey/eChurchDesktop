import 'package:material_ui/material_ui.dart';

/// Um relatório da central (Relatórios & Documentos > Relatórios). [group] agrupa na lista da esquerda.
class const ReportDefinition({
  required final String id,
  required final String group,
  required final String title,
  required final String description,
  required final IconData icon,
}) {
  /// Busca sem acento e sem diferença de maiúsculas, no título, no grupo e na descrição.
  bool matches(String term) {
    final wanted = foldText(term.trim());
    return wanted.isEmpty || [title, group, description].any((text) => foldText(text).contains(wanted));
  }

  static String foldText(String text) {
    const from = 'áàâãäéèêëíìîïóòôõöúùûüç';
    const to = 'aaaaaeeeeiiiiooooouuuuc';
    final lower = text.toLowerCase();
    final buffer = StringBuffer();
    for (final char in lower.split('')) {
      final index = from.indexOf(char);
      buffer.write(index < 0 ? char : to[index]);
    }
    return buffer.toString();
  }
}

/// Os relatórios disponíveis, na ordem da lista. Para um relatório novo: um item aqui, o painel dele em
/// `reports_screen.dart` e o que ele gera no `ReportsViewModel`.
abstract final class ReportCatalog {
  static const ministries = 'ministerios';

  static const all = [
    ReportDefinition(
      id: ministries,
      group: 'Ministérios',
      title: 'Ministérios',
      description: 'Os membros de cada ministério, com o cargo/função. Líder e vice-líder no topo; um ministério por página.',
      icon: Icons.diversity_3_outlined,
    ),
  ];
}
