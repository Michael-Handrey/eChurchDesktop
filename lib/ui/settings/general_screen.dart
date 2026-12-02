import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/domain/models/system/system_info.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/members/form/widgets/form_fields.dart';
import 'package:echurch_desktop/ui/settings/general_viewmodel.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class const GeneralBindings({super.key, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => GeneralViewModel(repository: context.read(), systemRules: context.read(), session: context.read(), folder: context.read()).initialized(),
    builder: (context, child) => screenBuilder(context),
  );
}

/// Configurações > Geral: "Sobre o sistema" (versão e autoria), "Regras do sistema" e "Pasta dos documentos".
class const GeneralScreen({super.key, required final GeneralViewModel viewModel}) extends StatelessWidget {
  static const developedBy = 'Desenvolvido por MHCodes - Michael Handrey dos Santos Augusto';

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      child: SingleChildScrollView(
        padding: const .symmetric(horizontal: 28, vertical: 24),
        child: ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) => Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              const Column(
                crossAxisAlignment: .start,
                spacing: 4,
                children: [
                  Text(
                    'Geral',
                    style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                  ),
                  Text('Sobre o sistema, as regras de idade usadas nos cadastros e a pasta dos documentos.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5)),
                ],
              ),
              _Card(
                title: 'Sobre o sistema',
                child: Column(
                  crossAxisAlignment: .start,
                  spacing: 6,
                  children: [
                    Text(
                      'eChurch  ·  versão ${viewModel.appVersion}',
                      style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    const Text(developedBy, style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ],
                ),
              ),
              _Rules(viewModel: viewModel),
              if (viewModel.showFolder) _FolderCard(viewModel: viewModel),
            ],
          ),
        ),
      ),
    );
  }
}

/// Regras de idade: o Administrador edita; os demais só veem.
class _Rules extends StatefulWidget {
  const _Rules({required this.viewModel});

  final GeneralViewModel viewModel;

  @override
  State<_Rules> createState() => _RulesState();
}

class _RulesState extends State<_Rules> {
  late final _child = TextEditingController();
  late final _member = TextEditingController();
  late final _adult = TextEditingController();
  SystemRules? _shown;
  var _localErrors = const <String, String>{};

  GeneralViewModel get _viewModel => widget.viewModel;

  void _fill(SystemRules rules) {
    _shown = rules;
    _child.text = '${rules.childMaxAge}';
    _member.text = '${rules.memberMinAge}';
    _adult.text = '${rules.adultAge}';
  }

  ({int? child, int? member, int? adult}) get _values => (child: int.tryParse(_child.text.trim()), member: int.tryParse(_member.text.trim()), adult: int.tryParse(_adult.text.trim()));

  bool get _changed {
    final rules = _viewModel.rules;
    final values = _values;
    return values.child != rules.childMaxAge || values.member != rules.memberMinAge || values.adult != rules.adultAge;
  }

  Future<void> _save() async {
    final values = _values;
    final errors = GeneralViewModel.validate(childMaxAge: values.child, memberMinAge: values.member, adultAge: values.adult);
    setState(() => _localErrors = errors);
    if (errors.isNotEmpty) return;
    await _viewModel.saveRules.execute(SystemRules(childMaxAge: values.child!, memberMinAge: values.member!, adultAge: values.adult!));
    final result = _viewModel.saveRules.result;
    _viewModel.saveRules.clearResult();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (result) {
          Error(:final error) => ErrorMessages.of(error),
          _ => 'Regras salvas. Valem a partir de agora.',
        }),
      ),
    );
  }

  @override
  void dispose() {
    _child.dispose();
    _member.dispose();
    _adult.dispose();
    super.dispose();
  }

  /// A dica embaixo do campo aparece inteira (quebra em linhas, sem cortar).
  Widget _field(TextEditingController controller, String field, String label, String helper) => TextField(
    key: ValueKey('rules-$field'),
    controller: controller,
    enabled: _viewModel.isAdmin,
    keyboardType: TextInputType.number,
    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(2)],
    onChanged: (_) => setState(() {
      _localErrors = {..._localErrors}..remove(field);
      _viewModel.clearError(field);
    }),
    decoration: formDecoration(
      label,
      error: _localErrors[field] ?? _viewModel.errorOf(field),
      helper: helper,
      suffix: const Padding(padding: .all(12), child: Text('anos')),
    ).copyWith(helperMaxLines: 4, errorMaxLines: 3),
  );

  @override
  Widget build(BuildContext context) {
    final rules = _viewModel.rules;
    // Regras novas chegaram (carga da API ou salvas): os campos mostram elas.
    if (_shown != rules) _fill(rules);
    final updated = rules.updatedAt == null ? 'Valores padrão (nunca alterados).' : 'Alteradas em ${DateFormField.format(rules.updatedAt)}${rules.updatedBy == null ? '' : ' por ${rules.updatedBy}'}.';

    return _Card(
      title: 'Regras do sistema',
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          Text(
            _viewModel.isAdmin ? 'As idades usadas nos cadastros, no painel e nas notificações. $updated' : 'As idades usadas nos cadastros (só o Administrador altera). $updated',
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          Row(
            crossAxisAlignment: .start,
            spacing: 16,
            children: [
              Expanded(child: _field(_child, 'childMaxAge', 'Criança até', 'Aparece como "criança" no painel e nos aniversariantes.')),
              Expanded(child: _field(_member, 'memberMinAge', 'Tornar membro a partir de', 'Batismo ou profissão de fé.')),
              Expanded(
                child: _field(
                  _adult,
                  'adultAge',
                  'Maioridade',
                  'Crianças e Adolescentes até ${rules.childrenMaxAge} anos; filtro "Menores de"; líder e vice de ministério; nome da mãe obrigatório.',
                ),
              ),
            ],
          ),
          if (_viewModel.isAdmin)
            Align(
              alignment: .centerRight,
              child: ListenableBuilder(
                listenable: _viewModel.saveRules,
                builder: (context, _) {
                  final saving = _viewModel.saveRules.running;
                  return FilledButton.icon(
                    onPressed: saving || !_changed ? null : _save,
                    icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnPrimary)) : const Icon(Icons.check, size: 18),
                    label: const Text('Salvar regras'),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// Pasta dos documentos (este computador): onde os PDFs são gravados, com escolher outra, abrir e voltar à padrão.
class const _FolderCard({required final GeneralViewModel viewModel}) extends StatelessWidget {
  static void _show(BuildContext context, String message) {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _choose(BuildContext context) async {
    final picked = await viewModel.pickFolder();
    if (picked == null || !context.mounted) return;
    await _apply(context, picked);
  }

  Future<void> _apply(BuildContext context, String? path) async {
    await viewModel.chooseFolder.execute(path);
    final result = viewModel.chooseFolder.result;
    viewModel.chooseFolder.clearResult();
    if (!context.mounted) return;
    _show(context, switch (result) {
      Ok(:final value) => path == null ? 'Voltou à pasta padrão: $value' : 'Os documentos passam a ser gravados em: $value',
      Error(:final error) => ErrorMessages.of(error),
      null => '',
    });
  }

  Future<void> _open(BuildContext context) async {
    await viewModel.openFolder.execute();
    final result = viewModel.openFolder.result;
    viewModel.openFolder.clearResult();
    if (result case Error(:final error) when context.mounted) _show(context, ErrorMessages.of(error));
  }

  @override
  Widget build(BuildContext context) {
    final path = viewModel.folderPath;
    final busy = viewModel.chooseFolder.running;
    return _Card(
      title: 'Pasta dos documentos',
      child: Column(
        crossAxisAlignment: .start,
        spacing: 10,
        children: [
          const Text(
            'Onde os PDFs (credenciais, relatórios, fichas, cartas e listas do Vaso de Oração) são gravados neste computador, '
            'cada tipo numa subpasta. A escolha vale só para este computador.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          Row(
            spacing: 8,
            children: [
              const Icon(Icons.folder_outlined, size: 20, color: AppColors.primary),
              Expanded(
                child: SelectableText(
                  path ?? 'Carregando…',
                  key: const ValueKey('documents-folder-path'),
                  style: const TextStyle(color: AppColors.textPrimary, fontSize: 14, fontWeight: FontWeight.w600),
                ),
              ),
              if (path != null)
                Container(
                  padding: const .symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(color: viewModel.isCustomFolder ? AppColors.infoBg : AppColors.primarySubtle, borderRadius: BorderRadius.circular(6)),
                  child: Text(
                    viewModel.isCustomFolder ? 'Escolhida' : 'Padrão',
                    style: TextStyle(color: viewModel.isCustomFolder ? AppColors.info : AppColors.primary, fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                ),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              FilledButton.tonalIcon(
                key: const ValueKey('documents-folder-choose'),
                onPressed: busy ? null : () => _choose(context),
                icon: const Icon(Icons.drive_folder_upload_outlined, size: 18),
                label: const Text('Escolher pasta…'),
              ),
              OutlinedButton.icon(
                key: const ValueKey('documents-folder-open'),
                onPressed: path == null ? null : () => _open(context),
                icon: const Icon(Icons.folder_open_outlined, size: 18),
                label: const Text('Abrir pasta'),
              ),
              if (viewModel.isCustomFolder)
                Tooltip(
                  message: 'A padrão: ${viewModel.standardFolder ?? ''}',
                  child: TextButton.icon(
                    key: const ValueKey('documents-folder-reset'),
                    onPressed: busy ? null : () => _apply(context, null),
                    icon: const Icon(Icons.restore, size: 18),
                    label: const Text('Voltar à padrão'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class const _Card({required final String title, required final Widget child}) extends StatelessWidget {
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
      spacing: 14,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.6),
        ),
        child,
      ],
    ),
  );
}
