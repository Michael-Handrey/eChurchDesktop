import 'package:echurch_core/domain/models/history/church_history.dart';
import 'package:echurch_core/ui/core/theme/theme.dart';
import 'package:echurch_core/ui/history/church_history_view.dart';
import 'package:echurch_desktop/ui/history/history_viewmodel.dart';
import 'package:echurch_desktop/ui/members/form/widgets/form_fields.dart';
import 'package:material_ui/material_ui.dart';

/// O formulário da História da Igreja, em seções. Cada campo guarda o próprio texto e avisa o ViewModel; a chave
/// leva a [HistoryViewModel.revision] (o rascunho mudou por fora: recria) e, nas listas, a chave do item.
class const HistoryForm({super.key, required final HistoryViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const .symmetric(horizontal: 28, vertical: 24),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 820),
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              const _MarkersHelp(),
              _OpeningSection(viewModel: viewModel),
              _ParagraphsSection(viewModel: viewModel),
              _HistorySection(
                title: 'Lema',
                child: _HistoryTextField(
                  fieldKey: ('history-motto', viewModel.revision),
                  label: 'Lema (opcional)',
                  initialValue: viewModel.draft.motto,
                  error: viewModel.errorOf('motto'),
                  hint: 'Aparece entre aspas, com destaque',
                  onChanged: (value) => viewModel.update((draft) => draft.copyWith(motto: value), field: 'motto'),
                ),
              ),
              _PillarsSection(viewModel: viewModel),
            ],
          ),
        ),
      ),
    );
  }
}

/// Como usar os marcadores nos textos.
class const _MarkersHelp() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const .symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: AppColors.infoBg, borderRadius: BorderRadius.circular(10)),
      child: const Row(
        crossAxisAlignment: .start,
        spacing: 10,
        children: [
          Icon(Icons.lightbulb_outline, size: 18, color: AppColors.info),
          Expanded(
            child: Text(
              'Nos textos: **assim** fica em destaque; {anos} vira os anos de ministério e {ano} o ano da fundação '
              '(ex.: "Hoje, com {anos} anos de ministério"). A prévia ao lado mostra como vai ficar.',
              style: TextStyle(color: AppColors.textPrimary, fontSize: 13, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

/// Data de fundação, título e texto de abertura.
class const _OpeningSection({required final HistoryViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = viewModel.draft;
    return _HistorySection(
      title: 'Abertura',
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          FormRow(
            flex: const [1, 3],
            children: [
              _FoundedOnField(
                key: ValueKey(('history-foundedOn', viewModel.revision)),
                initialValue: draft.foundedOn,
                error: viewModel.errorOf('foundedOn'),
                onChanged: (date) => viewModel.update((draft) => draft.withFoundedOn(date), field: 'foundedOn'),
              ),
              _HistoryTextField(
                fieldKey: ('history-title', viewModel.revision),
                label: 'Título',
                required: true,
                initialValue: draft.title,
                error: viewModel.errorOf('title'),
                onChanged: (value) => viewModel.update((draft) => draft.copyWith(title: value), field: 'title'),
              ),
            ],
          ),
          _HistoryTextField(
            fieldKey: ('history-opening', viewModel.revision),
            label: 'Texto de abertura',
            required: true,
            lines: 4,
            initialValue: draft.opening,
            error: viewModel.errorOf('opening'),
            hint: 'O primeiro parágrafo, em letra maior',
            onChanged: (value) => viewModel.update((draft) => draft.copyWith(opening: value), field: 'opening'),
          ),
        ],
      ),
    );
  }
}

/// A data de fundação (campo com máscara e calendário, que precisa do próprio controller).
class _FoundedOnField extends StatefulWidget {
  const _FoundedOnField({super.key, required this.initialValue, required this.error, required this.onChanged});

  final DateTime? initialValue;
  final String? error;
  final ValueChanged<DateTime?> onChanged;

  @override
  State<_FoundedOnField> createState() => _FoundedOnFieldState();
}

class _FoundedOnFieldState extends State<_FoundedOnField> {
  late final _controller = TextEditingController(text: DateFormField.format(widget.initialValue));

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DateFormField(
    controller: _controller,
    label: 'Fundação',
    required: true,
    error: widget.error,
    onChanged: widget.onChanged,
  );
}

/// Os parágrafos depois da abertura, com subir/descer/remover.
class const _ParagraphsSection({required final HistoryViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final paragraphs = viewModel.draft.paragraphs;
    final keys = viewModel.paragraphKeys;
    return _HistorySection(
      title: 'Parágrafos',
      subtitle: 'Até ${ChurchHistoryDraft.maxParagraphs}, na ordem em que aparecem.',
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          for (final (index, text) in paragraphs.indexed)
            Row(
              key: ValueKey(('history-paragraph-row', keys[index])),
              crossAxisAlignment: .start,
              spacing: 4,
              children: [
                Expanded(
                  child: _HistoryTextField(
                    fieldKey: ('history-paragraph', keys[index], viewModel.revision),
                    label: 'Parágrafo ${index + 1}',
                    lines: 3,
                    initialValue: text,
                    error: viewModel.errorOf('paragraphs[$index]'),
                    onChanged: (value) => viewModel.setParagraph(index, value),
                  ),
                ),
                _ItemButtons(
                  what: 'o parágrafo',
                  onUp: index == 0 ? null : () => viewModel.moveParagraph(index, -1),
                  onDown: index == paragraphs.length - 1 ? null : () => viewModel.moveParagraph(index, 1),
                  onRemove: () => viewModel.removeParagraph(index),
                ),
              ],
            ),
          Align(
            alignment: .centerLeft,
            child: OutlinedButton.icon(
              onPressed: viewModel.canAddParagraph ? viewModel.addParagraph : null,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Adicionar parágrafo'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Os cartões (pilares): ícone, etiqueta, título e texto.
class const _PillarsSection({required final HistoryViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final pillars = viewModel.draft.pillars;
    return _HistorySection(
      title: 'Cartões',
      subtitle: 'Até ${ChurchHistoryDraft.maxPillars}. No site ficam ao lado do texto; no app, embaixo.',
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          for (final (index, _) in pillars.indexed) _PillarEditor(key: ValueKey(('history-pillar', viewModel.pillarKeys[index])), viewModel: viewModel, index: index),
          Align(
            alignment: .centerLeft,
            child: OutlinedButton.icon(
              onPressed: viewModel.canAddPillar ? viewModel.addPillar : null,
              icon: const Icon(Icons.add, size: 18),
              label: const Text('Adicionar cartão'),
            ),
          ),
        ],
      ),
    );
  }
}

class const _PillarEditor({super.key, required final HistoryViewModel viewModel, required final int index}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final pillar = viewModel.draft.pillars[index];
    final count = viewModel.draft.pillars.length;
    final itemKey = viewModel.pillarKeys[index];
    final prefix = 'pillars[$index]';
    return Container(
      padding: const .all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: .start,
        spacing: 8,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .stretch,
              spacing: 12,
              children: [
                Text(
                  'Cartão ${index + 1}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                FormRow(
                  flex: const [3, 2, 3],
                  children: [
                    DropdownButtonFormField<HistoryPillarIcon>(
                      key: ValueKey(('history-pillar-icon', itemKey, viewModel.revision)),
                      initialValue: pillar.icon,
                      isExpanded: true,
                      decoration: formDecoration('Ícone', required: true, error: viewModel.errorOf('$prefix.icon')),
                      items: [
                        for (final icon in HistoryPillarIcon.values)
                          DropdownMenuItem(
                            value: icon,
                            child: Row(
                              spacing: 10,
                              children: [
                                SizedBox(
                                  width: 20,
                                  child: HistoryPillarIconView(icon: icon, color: AppColors.primaryLight),
                                ),
                                Flexible(child: Text(icon.label, overflow: TextOverflow.ellipsis)),
                              ],
                            ),
                          ),
                      ],
                      onChanged: (icon) {
                        if (icon != null) viewModel.setPillar(index, (pillar) => pillar.copyWith(icon: icon), field: 'icon');
                      },
                    ),
                    _HistoryTextField(
                      fieldKey: ('history-pillar-tag', itemKey, viewModel.revision),
                      label: 'Etiqueta',
                      required: true,
                      hint: 'Ex.: Desde {ano}',
                      initialValue: pillar.tag,
                      error: viewModel.errorOf('$prefix.tag'),
                      onChanged: (value) => viewModel.setPillar(index, (pillar) => pillar.copyWith(tag: value), field: 'tag'),
                    ),
                    _HistoryTextField(
                      fieldKey: ('history-pillar-title', itemKey, viewModel.revision),
                      label: 'Título',
                      required: true,
                      initialValue: pillar.title,
                      error: viewModel.errorOf('$prefix.title'),
                      onChanged: (value) => viewModel.setPillar(index, (pillar) => pillar.copyWith(title: value), field: 'title'),
                    ),
                  ],
                ),
                _HistoryTextField(
                  fieldKey: ('history-pillar-text', itemKey, viewModel.revision),
                  label: 'Texto',
                  required: true,
                  lines: 2,
                  initialValue: pillar.text,
                  error: viewModel.errorOf('$prefix.text'),
                  onChanged: (value) => viewModel.setPillar(index, (pillar) => pillar.copyWith(text: value), field: 'text'),
                ),
              ],
            ),
          ),
          _ItemButtons(
            what: 'o cartão',
            onUp: index == 0 ? null : () => viewModel.movePillar(index, -1),
            onDown: index == count - 1 ? null : () => viewModel.movePillar(index, 1),
            onRemove: () => viewModel.removePillar(index),
          ),
        ],
      ),
    );
  }
}

/// Subir, descer e remover um item da lista.
class const _ItemButtons({required final String what, final VoidCallback? onUp, final VoidCallback? onDown, required final VoidCallback onRemove}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        IconButton(tooltip: 'Subir $what', onPressed: onUp, icon: const Icon(Icons.arrow_upward, size: 18)),
        IconButton(tooltip: 'Descer $what', onPressed: onDown, icon: const Icon(Icons.arrow_downward, size: 18)),
        IconButton(
          tooltip: 'Remover $what',
          onPressed: onRemove,
          icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
        ),
      ],
    );
  }
}

/// Campo de texto que guarda o próprio texto; [lines] > 1 = várias linhas.
class const _HistoryTextField({
  required final Object fieldKey,
  required final String label,
  required final String initialValue,
  required final ValueChanged<String> onChanged,
  final String? error,
  final String? hint,
  final bool required = false,
  final int lines = 1,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TextFormField(
    key: ValueKey(fieldKey),
    initialValue: initialValue,
    minLines: lines,
    maxLines: lines == 1 ? 1 : null,
    keyboardType: lines == 1 ? TextInputType.text : TextInputType.multiline,
    onChanged: onChanged,
    decoration: formDecoration(label, required: required, error: error, hint: hint),
  );
}

/// Cartão de uma seção (título, explicação e campos).
class const _HistorySection({required final String title, final String? subtitle, required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const .fromLTRB(20, 16, 20, 20),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: AppColors.border),
    ),
    child: Column(
      crossAxisAlignment: .stretch,
      spacing: 16,
      children: [
        Column(
          crossAxisAlignment: .stretch,
          spacing: 4,
          children: [
            Text(
              title.toUpperCase(),
              style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.6),
            ),
            if (subtitle case final subtitle?) Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          ],
        ),
        child,
      ],
    ),
  );
}
