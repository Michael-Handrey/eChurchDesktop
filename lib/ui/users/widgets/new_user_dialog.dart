import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/member/member_form.dart';
import 'package:echurch_desktop/domain/models/user/managed_user.dart';
import 'package:echurch_desktop/ui/core/share/app_error_banner.dart';
import 'package:echurch_desktop/ui/core/share/app_password_field.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/share/password_rules.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/members/form/widgets/form_fields.dart';
import 'package:echurch_desktop/ui/users/users_viewmodel.dart';
import 'package:material_ui/material_ui.dart';

enum _PasswordMode { generate, choose }

/// Cadastro de usuário (só Administrador): login, nome, igreja, membro ligado (opcional), grupos e a senha
/// provisória (gerada ou definida). Fecha devolvendo o [CreatedUser] quando dá certo.
class const NewUserDialog({super.key, required final UsersViewModel viewModel}) extends StatefulWidget {
  static Future<CreatedUser?> show(BuildContext context, {required UsersViewModel viewModel}) => showDialog<CreatedUser>(
    context: context,
    barrierDismissible: false,
    builder: (_) => NewUserDialog(viewModel: viewModel),
  );

  @override
  State<NewUserDialog> createState() => _NewUserDialogState();
}

class _NewUserDialogState extends State<NewUserDialog> {
  final _login = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();
  final _groups = <int>{};
  late int? _churchId = widget.viewModel.defaultChurchId;
  SpouseOption? _person;
  var _mode = _PasswordMode.generate;
  String? _error;

  UsersViewModel get _viewModel => widget.viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel.createUser.addListener(_onResult);
    for (final controller in [_login, _name, _password]) {
      controller.addListener(() => setState(() => _error = null));
    }
  }

  void _onResult() {
    final command = _viewModel.createUser;
    switch (command.result) {
      case Ok<CreatedUser>(:final value):
        command.clearResult();
        Navigator.of(context).pop(value);
      case Error<CreatedUser>(:final error):
        command.clearResult();
        setState(() => _error = ErrorMessages.of(error));
      case null:
        setState(() {}); // running mudou
    }
  }

  bool get _canSubmit => _login.text.trim().isNotEmpty && _viewModel.loginProblem(_login.text) == null && _name.text.trim().isNotEmpty && _churchId != null && _groups.isNotEmpty && (_mode == _PasswordMode.generate || _viewModel.acceptsPasswordForLogin(_password.text, _login.text));

  void _submit() {
    if (!_canSubmit || _viewModel.createUser.running) return;
    _viewModel.createUser.execute(
      NewUser(
        login: _login.text.trim(),
        name: _name.text.trim(),
        churchId: _churchId!,
        groupIds: {..._groups},
        personId: _person?.id,
        temporaryPassword: _mode == _PasswordMode.choose ? _password.text : null,
      ),
    );
  }

  /// Escolher o membro preenche o nome, se ainda estiver vazio.
  void _selectPerson(SpouseOption? option) => setState(() {
    _person = option;
    if (option != null && _name.text.trim().isEmpty) _name.text = option.name;
    _error = null;
  });

  @override
  void dispose() {
    _viewModel.createUser.removeListener(_onResult);
    _login.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final running = _viewModel.createUser.running;
    final options = _viewModel.groupOptions;
    final churches = _viewModel.churches;
    const border = OutlineInputBorder();

    return AlertDialog(
      icon: const Icon(Icons.person_add_alt_1_outlined, color: AppColors.primary),
      title: const Text('Novo usuário'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            spacing: 12,
            children: [
              TextField(
                key: const ValueKey('new-user-login'),
                controller: _login,
                enabled: !running,
                autofocus: true,
                maxLength: 50,
                decoration: InputDecoration(
                  isDense: true,
                  border: border,
                  labelText: 'Login',
                  prefixIcon: const Icon(Icons.alternate_email, size: 20),
                  helperText: 'Usado para entrar no sistema. Sem espaço nem acento.',
                  errorText: _viewModel.loginProblem(_login.text),
                  counterText: '',
                ),
              ),
              TextField(
                key: const ValueKey('new-user-name'),
                controller: _name,
                enabled: !running,
                maxLength: NewUser.nameMax,
                decoration: const InputDecoration(
                  isDense: true,
                  border: border,
                  labelText: 'Nome',
                  prefixIcon: Icon(Icons.badge_outlined, size: 20),
                  counterText: '',
                ),
              ),
              DropdownButtonFormField<int>(
                key: const ValueKey('new-user-church'),
                initialValue: _churchId,
                isExpanded: true,
                decoration: const InputDecoration(
                  isDense: true,
                  border: border,
                  labelText: 'Igreja',
                  prefixIcon: Icon(Icons.church_outlined, size: 20),
                ),
                items: [for (final church in churches) DropdownMenuItem(value: church.id, child: Text(church.name))],
                onChanged: running
                    ? null
                    : (value) => setState(() {
                        _churchId = value;
                        _error = null;
                      }),
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: LookupField<SpouseOption>(
                      label: 'Membro (opcional)',
                      selected: _person,
                      labelOf: (option) => option.name,
                      subtitleOf: (option) => option.church,
                      search: _viewModel.searchMembers,
                      enabled: !running,
                      helper: 'O cadastro de membro do usuário: mostra de quais ministérios ele é líder.',
                      onSelected: _selectPerson,
                    ),
                  ),
                  if (_person != null) IconButton(tooltip: 'Tirar o membro', onPressed: running ? null : () => _selectPerson(null), icon: const Icon(Icons.link_off, size: 20)),
                ],
              ),
              const _SectionTitle('Grupos'),
              if (options.isEmpty)
                const Text('Nenhum grupo cadastrado. Crie um na aba "Grupos e permissões".')
              else
                Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Column(
                    children: [
                      for (final option in options)
                        CheckboxListTile(
                          value: _groups.contains(option.group.id),
                          onChanged: running
                              ? null
                              : (value) => setState(() {
                                  (value ?? false) ? _groups.add(option.group.id) : _groups.remove(option.group.id);
                                  _error = null;
                                }),
                          title: Text(option.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(option.permissionsLabel, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                          controlAffinity: .leading,
                          dense: true,
                        ),
                    ],
                  ),
                ),
              const _SectionTitle('Senha provisória'),
              const Text(
                'O usuário entra com ela uma vez e o sistema pede uma senha nova no primeiro acesso.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
              ),
              SegmentedButton<_PasswordMode>(
                segments: const [
                  ButtonSegment(value: .generate, icon: Icon(Icons.auto_awesome_outlined), label: Text('Gerar automaticamente')),
                  ButtonSegment(value: .choose, icon: Icon(Icons.edit_outlined), label: Text('Definir senha')),
                ],
                selected: {_mode},
                onSelectionChanged: running
                    ? null
                    : (selection) => setState(() {
                        _mode = selection.first;
                        _error = null;
                      }),
              ),
              if (_mode == _PasswordMode.choose) ...[
                AppPasswordField(
                  controller: _password,
                  enabled: !running,
                  label: 'Senha provisória',
                  hint: 'Digite a senha provisória',
                  autofillHints: const [AutofillHints.newPassword],
                  onSubmitted: _submit,
                ),
                PasswordRulesWidget(rules: _viewModel.rulesForLogin(_password.text, _login.text)),
              ],
              if (_error case final message?) AppErrorBanner(message: message),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: running ? null : () => Navigator.of(context).pop(), child: const Text('Cancelar')),
        FilledButton(
          onPressed: running || !_canSubmit ? null : _submit,
          child: running ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Cadastrar'),
        ),
      ],
    );
  }
}

class const _SectionTitle(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
  );
}
