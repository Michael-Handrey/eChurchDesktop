import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/member/member.dart';
import 'package:echurch_desktop/domain/models/report/member_document.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/documents/documents_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class const DocumentsBindings({super.key, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => DocumentsViewModel(reports: context.read(), members: context.read(), documents: context.read()),
    builder: (context, child) => screenBuilder(context),
  );
}

/// Relatórios & Documentos > Documentos: os documentos à esquerda e, à direita, o escolhido: o membro (busca pelo nome)
/// e, nas cartas, a igreja de destino. O PDF fica em Documentos\eChurch\Documentos e abre no leitor.
class const DocumentsScreen({super.key, required final DocumentsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const .symmetric(horizontal: 28, vertical: 24),
      child: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.searchMembers, viewModel.generate]),
        builder: (context, _) => Column(
          crossAxisAlignment: .stretch,
          spacing: 16,
          children: [
            const Column(
              crossAxisAlignment: .start,
              spacing: 4,
              children: [
                Text(
                  'Documentos',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                ),
                Text(
                  'Escolha o documento, o membro e gere o PDF (com a assinatura da credencial). Ele fica em Documentos\\eChurch\\Documentos.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
                ),
              ],
            ),
            Expanded(
              child: Row(
                crossAxisAlignment: .stretch,
                spacing: 16,
                children: [
                  SizedBox(width: 280, child: _DocumentList(viewModel: viewModel)),
                  Expanded(child: _DocumentPanel(viewModel: viewModel)),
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

ShapeBorder get _cardShape => RoundedRectangleBorder(
  borderRadius: BorderRadius.circular(12),
  side: const BorderSide(color: AppColors.border),
);

IconData _iconOf(MemberDocumentType type) => switch (type) {
  MemberDocumentType.declaration => Icons.verified_outlined,
  MemberDocumentType.recommendation => Icons.mail_outline,
  MemberDocumentType.transfer => Icons.move_up_outlined,
};

/// A lista da esquerda: os documentos.
class const _DocumentList({required final DocumentsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: _cardShape,
    clipBehavior: .antiAlias,
    child: ListView(
      padding: const .symmetric(vertical: 8),
      children: [
        const Padding(
          padding: .fromLTRB(16, 10, 16, 4),
          child: Text(
            'DE MEMBRO',
            style: TextStyle(color: AppColors.textMuted, fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 0.6),
          ),
        ),
        for (final type in MemberDocumentType.values)
          Padding(
            padding: const .symmetric(horizontal: 8, vertical: 1),
            child: ListTile(
              dense: true,
              selected: type == viewModel.type,
              selectedTileColor: AppColors.surfaceSubtle,
              selectedColor: AppColors.primary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              leading: Icon(_iconOf(type), size: 20),
              title: Text(type.title, style: const TextStyle(fontWeight: FontWeight.w600)),
              onTap: () => viewModel.selectType(type),
            ),
          ),
      ],
    ),
  );
}

/// O documento escolhido: título, descrição, membro, destino (nas cartas) e "Gerar PDF".
class const _DocumentPanel({required final DocumentsViewModel viewModel}) extends StatelessWidget {
  Future<void> _generate(BuildContext context) async {
    await viewModel.generate.execute();
    final result = viewModel.generate.result;
    viewModel.generate.clearResult();
    if (!context.mounted) return;
    final message = switch (result) {
      Ok(:final value) when value.isNotEmpty => 'Documento gerado. Arquivo: $value',
      Error(:final error) => ErrorMessages.of(error),
      _ => null,
    };
    if (message != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 6)));
  }

  @override
  Widget build(BuildContext context) {
    final type = viewModel.type;
    final running = viewModel.generate.running;
    return Material(
      color: AppColors.surface,
      shape: _cardShape,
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
                _DocumentHeader(type: type),
                const Divider(height: 8, color: AppColors.border),
                _MemberPicker(viewModel: viewModel),
                if (type.needsDestination) _DestinationFields(viewModel: viewModel),
                Align(
                  alignment: .centerRight,
                  child: FilledButton.icon(
                    onPressed: viewModel.canGenerate ? () => _generate(context) : null,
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

/// Ícone, título e descrição (uma linha) do documento escolhido.
class const _DocumentHeader({required final MemberDocumentType type}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: .start,
    spacing: 12,
    children: [
      Container(
        padding: const .all(10),
        decoration: BoxDecoration(color: AppColors.surfaceSubtle, borderRadius: BorderRadius.circular(10)),
        child: Icon(_iconOf(type), color: AppColors.primary),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: .start,
          spacing: 4,
          children: [
            Text(
              type.title,
              style: const TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.w700),
            ),
            Text(
              type.description,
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

/// O membro: busca pelo nome (membros ativos) ou, escolhido, o nome com "Trocar".
class const _MemberPicker({required final DocumentsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final member = viewModel.member;
    if (member != null) return _SelectedMember(member: member, onChange: viewModel.generate.running ? null : viewModel.clearMember);
    final searching = viewModel.searchMembers.running;
    final error = switch (viewModel.searchMembers.result) {
      Error(:final error) => ErrorMessages.of(error),
      _ => null,
    };
    final short = viewModel.search.trim().length < DocumentsViewModel.minSearch;
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        TextFormField(
          key: const ValueKey('documents-member-search'),
          initialValue: viewModel.search,
          autofocus: true,
          onChanged: viewModel.setSearch,
          decoration: _decoration('Membro', Icons.person_search_outlined, hint: 'Digite o nome do membro').copyWith(
            errorText: error,
            suffixIcon: searching
                ? const Padding(
                    padding: .all(12),
                    child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  )
                : null,
          ),
        ),
        if (viewModel.results.isNotEmpty) _SearchResults(results: viewModel.results, onSelect: viewModel.selectMember) else if (!short && !searching && error == null && viewModel.searchMembers.result != null) const Text('Nenhum membro ativo com esse nome.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
      ],
    );
  }
}

/// Os membros encontrados: clicar escolhe.
class const _SearchResults({required final List<MemberRow> results, required final ValueChanged<MemberRow> onSelect}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: const BorderSide(color: AppColors.border),
    ),
    clipBehavior: .antiAlias,
    child: Column(
      children: [
        for (final row in results)
          ListTile(
            dense: true,
            leading: const Icon(Icons.person_outline, size: 20),
            title: Text(row.name, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text([?row.ecclesiasticalRoleName, ?row.churchName].join('  ·  ')),
            onTap: () => onSelect(row),
          ),
      ],
    ),
  );
}

/// O membro escolhido, com o botão de trocar.
class const _SelectedMember({required final MemberRow member, required final VoidCallback? onChange}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => InputDecorator(
    decoration: _decoration('Membro', Icons.person_outline),
    child: Row(
      spacing: 8,
      children: [
        Expanded(
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: member.name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if ([?member.ecclesiasticalRoleName, ?member.churchName].isNotEmpty)
                  TextSpan(
                    text: '  ·  ${[?member.ecclesiasticalRoleName, ?member.churchName].join('  ·  ')}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
              ],
            ),
            maxLines: 1,
            overflow: .ellipsis,
          ),
        ),
        TextButton.icon(
          key: const ValueKey('documents-change-member'),
          onPressed: onChange,
          // Compacto: o campo fica da mesma altura dos outros.
          style: TextButton.styleFrom(
            visualDensity: VisualDensity.compact,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            minimumSize: const Size(0, 24),
            padding: const .symmetric(horizontal: 8),
          ),
          icon: const Icon(Icons.swap_horiz, size: 18),
          label: const Text('Trocar'),
        ),
      ],
    ),
  );
}

/// Cartas: a igreja que recebe (obrigatória) e a cidade dela.
class const _DestinationFields({required final DocumentsViewModel viewModel}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    crossAxisAlignment: .start,
    children: [
      Expanded(
        flex: 3,
        child: TextFormField(
          key: const ValueKey('documents-destination-church'),
          initialValue: viewModel.destinationChurch,
          onChanged: viewModel.setDestinationChurch,
          decoration: _decoration('Igreja de destino *', Icons.church_outlined, hint: 'Ex.: Igreja Batista Central'),
        ),
      ),
      Expanded(
        flex: 2,
        child: TextFormField(
          key: const ValueKey('documents-destination-city'),
          initialValue: viewModel.destinationCity,
          onChanged: viewModel.setDestinationCity,
          decoration: _decoration('Cidade', Icons.location_city_outlined, hint: 'Ex.: Londrina - PR'),
        ),
      ),
    ],
  );
}
