import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/member/member_form.dart';
import 'package:echurch_desktop/domain/models/user/managed_user.dart';
import 'package:echurch_desktop/ui/members/form/widgets/form_fields.dart';
import 'package:echurch_desktop/ui/core/share/app_error_banner.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/users/users_viewmodel.dart';
import 'package:material_ui/material_ui.dart';

/// Login, nome, igreja, membro ligado e grupos do usuário. Fecha devolvendo `true` quando salvou.
/// Trocar o login encerra as sessões do usuário; o administrador não troca o próprio login.
class const UserAccessDialog({
  super.key,
  required final UsersViewModel viewModel,
  required final ManagedUser user,
}) extends StatefulWidget {
  static Future<bool?> show(BuildContext context, {required UsersViewModel viewModel, required ManagedUser user}) => showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (_) => UserAccessDialog(viewModel: viewModel, user: user),
  );

  @override
  State<UserAccessDialog> createState() => _UserAccessDialogState();
}

class _UserAccessDialogState extends State<UserAccessDialog> {
  late final _selected = {...widget.user.groupIds};
  late final _login = TextEditingController(text: widget.user.login);
  late final _name = TextEditingController(text: widget.user.name);
  late int? _churchId = widget.user.churchId;
  late SpouseOption? _person = widget.user.personId == null ? null : SpouseOption(id: widget.user.personId, name: widget.user.personName ?? '');
  String? _error;

  ManagedUser get _user => widget.user;

  @override
  void initState() {
    super.initState();
    widget.viewModel.updateAccess.addListener(_onResult);
    for (final controller in [_login, _name]) {
      controller.addListener(() => setState(() => _error = null));
    }
  }

  void _onResult() {
    final command = widget.viewModel.updateAccess;
    switch (command.result) {
      case Ok<void>():
        command.clearResult();
        Navigator.of(context).pop(true);
      case Error<void>(:final error):
        command.clearResult();
        setState(() => _error = ErrorMessages.of(error));
      case null:
        setState(() {}); // running mudou
    }
  }

  bool get _groupsChanged => _selected.length != _user.groupIds.length || !_selected.containsAll(_user.groupIds);

  bool get _loginChanged => _login.text.trim() != _user.login;

  bool get _profileChanged => _loginChanged || _name.text.trim() != _user.name;

  bool get _profileValid => _login.text.trim().isNotEmpty && widget.viewModel.loginProblem(_login.text, editing: _user) == null && _name.text.trim().isNotEmpty;

  bool get _changed => _profileChanged || _churchId != _user.churchId || _person?.id != _user.personId || _groupsChanged;

  void _toggle(int id, bool selected) => setState(() {
    selected ? _selected.add(id) : _selected.remove(id);
    _error = null;
  });

  void _submit() {
    if (!_changed || !_profileValid || _selected.isEmpty || widget.viewModel.updateAccess.running) return;
    widget.viewModel.updateAccess.execute((
      user: _user,
      login: _login.text.trim(),
      name: _name.text.trim(),
      churchId: _churchId,
      personId: _person?.id,
      groupIds: {..._selected},
    ));
  }

  @override
  void dispose() {
    widget.viewModel.updateAccess.removeListener(_onResult);
    _login.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final running = widget.viewModel.updateAccess.running;
    final options = widget.viewModel.groupOptions;
    final churches = widget.viewModel.churchChoicesFor(_user.churchId);
    final self = widget.viewModel.isCurrentUser(_user);

    return AlertDialog(
      icon: const Icon(Icons.manage_accounts_outlined, color: AppColors.primary),
      title: Text('Editar ${_user.name}'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            spacing: 12,
            children: [
              TextField(
                key: const ValueKey('edit-user-login'),
                controller: _login,
                // O próprio login não: a sessão do administrador cairia.
                enabled: !running && !self,
                maxLength: 50,
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(),
                  labelText: 'Login',
                  prefixIcon: const Icon(Icons.alternate_email, size: 20),
                  helperText: self
                      ? 'Você não pode trocar o seu próprio login.'
                      : _loginChanged
                      ? 'Ao salvar, as sessões abertas deste usuário são encerradas: ele entra de novo com o login novo e a mesma senha.'
                      : null,
                  helperMaxLines: 3,
                  errorText: widget.viewModel.loginProblem(_login.text, editing: _user),
                  counterText: '',
                ),
              ),
              TextField(
                key: const ValueKey('edit-user-name'),
                controller: _name,
                enabled: !running,
                maxLength: NewUser.nameMax,
                decoration: InputDecoration(
                  isDense: true,
                  border: const OutlineInputBorder(),
                  labelText: 'Nome',
                  prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                  errorText: _name.text.trim().isEmpty ? 'Informe o nome.' : null,
                  counterText: '',
                ),
              ),
              const SizedBox(height: 4),
              const _SectionTitle('Igreja'),
              DropdownButtonFormField<int>(
                // Igreja que não está na lista (ex.: excluída) aparece vazia até escolher outra.
                initialValue: churches.any((church) => church.id == _churchId) ? _churchId : null,
                isExpanded: true,
                decoration: const InputDecoration(
                  isDense: true,
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.church_outlined, size: 20),
                  hintText: 'Escolha a igreja',
                ),
                items: [for (final church in churches) DropdownMenuItem(value: church.id, child: Text(church.label))],
                onChanged: running
                    ? null
                    : (value) => setState(() {
                        _churchId = value;
                        _error = null;
                      }),
              ),
              const SizedBox(height: 4),
              const _SectionTitle('Membro'),
              const Text(
                'O cadastro de membro deste usuário. É o que mostra de quais ministérios ele é líder '
                '(grupo Líder de ministério).',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
              ),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: LookupField<SpouseOption>(
                      label: 'Membro',
                      selected: _person,
                      labelOf: (option) => option.name,
                      subtitleOf: (option) => option.church,
                      search: widget.viewModel.searchMembers,
                      enabled: !running,
                      onSelected: (option) => setState(() {
                        _person = option;
                        _error = null;
                      }),
                    ),
                  ),
                  if (_person != null)
                    IconButton(
                      tooltip: 'Desfazer o vínculo',
                      onPressed: running
                          ? null
                          : () => setState(() {
                              _person = null;
                              _error = null;
                            }),
                      icon: const Icon(Icons.link_off, size: 20),
                    ),
                ],
              ),
              const SizedBox(height: 4),
              const _SectionTitle('Grupos'),
              const Text(
                'As permissões do usuário são as dos grupos marcados. A mudança vale na próxima '
                'renovação da sessão dele (em até 15 minutos) ou quando ele entrar de novo.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13, height: 1.4),
              ),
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
                          value: _selected.contains(option.group.id),
                          onChanged: running ? null : (value) => _toggle(option.group.id, value ?? false),
                          title: Text(option.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(option.permissionsLabel, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                          controlAffinity: .leading,
                          dense: true,
                        ),
                    ],
                  ),
                ),
              // A API exige pelo menos um grupo (a entidade User não aceita usuário sem grupo).
              if (_selected.isEmpty && options.isNotEmpty)
                const Text(
                  'Escolha pelo menos um grupo.',
                  style: TextStyle(color: AppColors.error, fontSize: 12.5),
                ),
              if (_error case final message?) AppErrorBanner(message: message),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: running ? null : () => Navigator.of(context).pop(false), child: const Text('Cancelar')),
        FilledButton(
          onPressed: running || !_changed || !_profileValid || _selected.isEmpty ? null : _submit,
          child: running ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Salvar'),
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
