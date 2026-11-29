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
    create: (context) => GeneralViewModel(repository: context.read(), systemRules: context.read(), session: context.read()).initialized(),
    builder: (context, child) => screenBuilder(context),
  );
}

/// Configurações > Geral: "Sobre o sistema" (versão e autoria) e "Regras do sistema".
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
                  Text('Sobre o sistema e as regras de idade usadas nos cadastros.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5)),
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
