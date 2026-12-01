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
  static const children = 'criancas';
  static const birthdays = 'aniversariantes';

  static const all = [
    ReportDefinition(
      id: ministries,
      group: 'Ministérios',
      title: 'Ministérios',
      description: 'Os membros de cada ministério, com o cargo/função. Líder e vice-líder no topo; um ministério por página.',
      icon: Icons.diversity_3_outlined,
    ),
    ReportDefinition(
      id: children,
      group: 'Crianças e Adolescentes',
      title: 'Crianças e Adolescentes',
      description:
          'Os menores numa faixa de idade (cadastro de Crianças e Adolescentes e membros), uma lista por igreja, com a idade '
          'numa data (ex.: Dia das Crianças), nascimento, origem, responsáveis e telefone. No fim, o total e a contagem por idade.',
      icon: Icons.child_care_outlined,
    ),
    ReportDefinition(
      id: birthdays,
      group: 'Membros',
      title: 'Aniversariantes do mês',
      description:
          'Membros e crianças que fazem aniversário no mês, em ordem de dia, com a idade que completam, nascimento, origem, '
          'cargo, igreja e telefone.',
      icon: Icons.cake_outlined,
    ),
  ];
}
