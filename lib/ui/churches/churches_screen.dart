import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/church/church_details.dart';
import 'package:echurch_desktop/ui/churches/churches_bindings.dart';
import 'package:echurch_desktop/ui/churches/churches_viewmodel.dart';
import 'package:echurch_desktop/ui/churches/form/church_form_screen.dart';
import 'package:echurch_desktop/ui/core/share/confirm_dialog.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/members/form/widgets/form_fields.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Igrejas (só Administrador): sede e filiais, ativas e desativadas. "Nova igreja" cadastra uma filial;
/// "Editar" abre o formulário no lugar da lista; "Desativar" tira a igreja do seletor e dos cadastros novos
/// (nada é apagado). A sede e igreja com usuários ativos não se desativam.
class const ChurchesScreen({super.key, required final ChurchesViewModel viewModel}) extends StatelessWidget {
  static void _show(BuildContext context, String message) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _toggleActive(BuildContext context, ChurchDetails church) async {
    if (church.active) {
      final confirmed = await ConfirmDialog.show(
        context,
        icon: Icons.block,
        color: AppColors.warning,
        title: 'Desativar ${church.name}?',
        message:
            'Ela sai do seletor da barra superior e não recebe cadastros novos (membros, crianças, ministérios, '
            'pedidos de oração e usuários). ${_members(church.memberCount)} continuam nela, e nada é apagado. '
            'Dá para reativar depois.',
        confirmLabel: 'Desativar',
      );
      if (!confirmed || !context.mounted) return;
    }
    await viewModel.setActive.execute((church: church, active: !church.active));
    final result = viewModel.setActive.result;
    viewModel.setActive.clearResult();
    if (context.mounted) {
      _show(context, switch (result) {
        Error(:final error) => ErrorMessages.of(error),
        _ => '${church.name} foi ${church.active ? 'desativada' : 'reativada'}.',
      });
    }
  }

  static String _members(int count) => count == 1 ? 'O membro ativo' : 'Os $count membros ativos';

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        if (viewModel.form case (:final church)) {
          return ChurchFormBindings(
            key: ValueKey(('church-form', church?.id)),
            church: church,
            screenBuilder: (formContext) => ChurchFormScreen(
              viewModel: formContext.read(),
              onClose: (saved) {
                viewModel.closeForm(saved: saved);
                if (saved != null) _show(context, church == null ? 'Igreja cadastrada.' : 'Alterações salvas.');
              },
            ),
          );
        }
        return Container(
          color: AppColors.background,
          padding: const .symmetric(horizontal: 28, vertical: 24),
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 16,
            children: [
              Row(
                crossAxisAlignment: .end,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: .start,
                      spacing: 4,
                      children: [
                        Text(
                          'Igrejas',
                          style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                        ),
                        Text(
                          'A sede e as filiais: dados, endereço, contato e diretoria. Igreja não é excluída; desativa-se.',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
                        ),
                      ],
                    ),
                  ),
                  ListenableBuilder(
                    listenable: viewModel.load,
                    builder: (context, _) => IconButton(
                      tooltip: 'Atualizar lista',
                      onPressed: viewModel.load.running ? null : viewModel.load.execute,
                      icon: const Icon(Icons.refresh),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(onPressed: viewModel.openNew, icon: const Icon(Icons.add_business_outlined, size: 18), label: const Text('Nova igreja')),
                ],
              ),
              Expanded(
                child: _Content(viewModel: viewModel, onToggleActive: (church) => _toggleActive(context, church)),
              ),
            ],
          ),
        );
      },
    );
  }
}

class const _Content({required final ChurchesViewModel viewModel, required final ValueChanged<ChurchDetails> onToggleActive}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel.load,
      builder: (context, _) {
        final load = viewModel.load;
        if (load.running && viewModel.churches.isEmpty) {
          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
        }
        if (load.result case Error(:final error)) {
          return Center(
            child: Column(
              mainAxisSize: .min,
              spacing: 12,
              children: [
                const Icon(Icons.cloud_off_outlined, size: 40, color: AppColors.textMuted),
                Text(
                  ErrorMessages.of(error),
                  textAlign: .center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
                FilledButton.tonal(onPressed: load.execute, child: const Text('Tentar de novo')),
              ],
            ),
          );
        }
        return ListView.separated(
          itemCount: viewModel.churches.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final church = viewModel.churches[index];
            return _ChurchCard(church: church, onEdit: () => viewModel.openEdit(church), onToggleActive: () => onToggleActive(church));
          },
        );
      },
    );
  }
}

/// Uma igreja: nome, situação, CNPJ, endereço, contato, presidente e quantos membros/usuários tem.
class const _ChurchCard({required final ChurchDetails church, required final VoidCallback onEdit, required final VoidCallback onToggleActive}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final draft = church.draft;
    final cnpj = draft.cnpj.replaceAll(RegExp(r'\D'), '');
    final street = [?draft.streetType?.label, draft.streetName, draft.streetNumber].where((part) => part.trim().isNotEmpty).join(' ');
    final place = [?draft.district?.name, ?draft.city?.label].join(' · ');
    final contact = [draft.phone, draft.email].where((part) => part.trim().isNotEmpty).join('  ·  ');
    final president = draft.officers[ChurchOffice.president]?.name;
    final deactivateReason = church.headquarters
        ? 'A sede não é desativada'
        : church.activeUserCount > 0
        ? 'Há ${church.activeUserCount == 1 ? '1 usuário ativo' : '${church.activeUserCount} usuários ativos'} nesta igreja: troque a igreja deles antes'
        : 'Tirar do seletor e dos cadastros novos';

    return Container(
      padding: const .fromLTRB(20, 16, 16, 16),
      decoration: BoxDecoration(
        color: church.active ? AppColors.surface : AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        spacing: 16,
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primarySubtle,
            child: Icon(church.headquarters ? Icons.account_balance_outlined : Icons.church_outlined, color: AppColors.primary, size: 22),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 4,
              children: [
                Row(
                  spacing: 8,
                  children: [
                    Flexible(
                      child: Text(
                        church.name,
                        overflow: .ellipsis,
                        style: const TextStyle(color: AppColors.textPrimary, fontSize: 15.5, fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (!church.active) const _Tag('Desativada', color: AppColors.warning),
                  ],
                ),
                Text(
                  [draft.tradeName, if (cnpj.length == 14) 'CNPJ ${MaskFormatter.apply('##.###.###/####-##', cnpj)}'].where((part) => part.isNotEmpty).join('  ·  '),
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                ),
                if (street.isNotEmpty || place.isNotEmpty) Text([street, place].where((part) => part.isNotEmpty).join(' — '), style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                if (contact.isNotEmpty) Text(contact, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
                Text(
                  [
                    if (president != null) 'Presidente: $president',
                    church.memberCount == 1 ? '1 membro ativo' : '${church.memberCount} membros ativos',
                    if (church.activeUserCount > 0) church.activeUserCount == 1 ? '1 usuário' : '${church.activeUserCount} usuários',
                  ].join('  ·  '),
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
          OutlinedButton.icon(onPressed: onEdit, icon: const Icon(Icons.edit_outlined, size: 18), label: const Text('Editar')),
          if (church.active)
            Tooltip(
              message: deactivateReason,
              child: OutlinedButton.icon(
                onPressed: church.canDeactivate ? onToggleActive : null,
                style: OutlinedButton.styleFrom(foregroundColor: AppColors.warning),
                icon: const Icon(Icons.block, size: 18),
                label: const Text('Desativar'),
              ),
            )
          else
            OutlinedButton.icon(onPressed: onToggleActive, icon: const Icon(Icons.restore, size: 18), label: const Text('Reativar')),
        ],
      ),
    );
  }
}

class const _Tag(final String text, {required final Color color}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    padding: const .symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(6)),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 11.5, fontWeight: FontWeight.w700),
    ),
  );
}
