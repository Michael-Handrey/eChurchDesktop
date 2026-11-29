import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/member/member_form.dart';
import 'package:echurch_desktop/domain/models/notification/app_notification.dart';
import 'package:echurch_desktop/ui/children/children_screen.dart';
import 'package:echurch_desktop/ui/children/widgets/child_form_dialog.dart';
import 'package:echurch_desktop/ui/core/share/confirm_dialog.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/dashboard/dashboard_viewmodel.dart';
import 'package:echurch_desktop/ui/members/members_viewmodel.dart';
import 'package:echurch_desktop/ui/notifications/notifications_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Tela "Notificações" (sino da barra superior): os avisos para a secretaria decidir, mais recentes primeiro.
/// "Abrir" leva ao cadastro (criança) ou direto à revisão em Membros (duplicados, cônjuges); "Dispensar" tira o caso.
class const NotificationsScreen({super.key, required final NotificationsViewModel viewModel}) extends StatelessWidget {
  static IconData iconOf(NotificationKind kind) => switch (kind) {
    NotificationKind.childNoMinistry => Icons.diversity_3_outlined,
    NotificationKind.childOutOfRange => Icons.swap_horiz,
    NotificationKind.childAdult => Icons.cake_outlined,
    NotificationKind.duplicates => Icons.content_copy_outlined,
    NotificationKind.spouseReview => Icons.favorite_border,
    NotificationKind.other => Icons.notifications_none_outlined,
  };

  Future<void> _open(BuildContext context, AppNotification notification) async {
    switch (notification.target) {
      case NotificationTarget.child when notification.targetId != null:
        final saved = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (_) => ChildrenBindings(
            screenBuilder: (dialogContext) => ChildFormDialog(
              viewModel: dialogContext.read(),
              childId: notification.targetId,
              onMakeMember: (details) => context.read<DashboardViewModel>().openNewMember(details.toMemberDraft()),
            ),
          ),
        );
        if (saved ?? false) await viewModel.load.execute();
      case NotificationTarget.duplicates:
        context.read<DashboardViewModel>().openMembers(MembersView.duplicates);
      case NotificationTarget.spouseReview:
        context.read<DashboardViewModel>().openMembers(MembersView.spouseReview);
      default:
    }
  }

  Future<void> _dismiss(BuildContext context, AppNotification notification) async {
    final confirmed = await ConfirmDialog.show(
      context,
      icon: Icons.notifications_off_outlined,
      color: AppColors.primary,
      title: 'Dispensar a notificação?',
      message: '“${notification.title}” sai da lista e não volta (fica registrado quem dispensou).',
      confirmLabel: 'Dispensar',
    );
    if (!confirmed || !context.mounted) return;
    await viewModel.dismiss.execute(notification);
    final result = viewModel.dismiss.result;
    viewModel.dismiss.clearResult();
    if (result case Error(:final error) when context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(ErrorMessages.of(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const .symmetric(horizontal: 28, vertical: 24),
      child: ListenableBuilder(
        listenable: Listenable.merge([viewModel, viewModel.load]),
        builder: (context, _) {
          final load = viewModel.load;
          final items = viewModel.items;
          return Column(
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
                          'Notificações',
                          style: TextStyle(color: AppColors.textPrimary, fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.3),
                        ),
                        Text('Avisos para a secretaria decidir. Somem quando a situação é resolvida.', style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5)),
                      ],
                    ),
                  ),
                  IconButton(tooltip: 'Atualizar', onPressed: load.running ? null : load.execute, icon: const Icon(Icons.refresh)),
                ],
              ),
              Expanded(
                child: switch (load.result) {
                  _ when load.running && items.isEmpty => const Center(child: CircularProgressIndicator(color: AppColors.primary)),
                  Error(:final error) when items.isEmpty => Center(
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
                  ),
                  _ when items.isEmpty => const Center(
                    child: Column(
                      mainAxisSize: .min,
                      spacing: 12,
                      children: [
                        Icon(Icons.notifications_none_outlined, size: 40, color: AppColors.textMuted),
                        Text('Nenhuma notificação.', style: TextStyle(color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                  _ => ListView.separated(
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) => _NotificationCard(
                      notification: items[index],
                      onOpen: () => _open(context, items[index]),
                      onDismiss: items[index].dismissable ? () => _dismiss(context, items[index]) : null,
                    ),
                  ),
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class const _NotificationCard({required final AppNotification notification, required final VoidCallback onOpen, final VoidCallback? onDismiss}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final details = [
      if (notification.date case final date?) MembersViewModel.formatDate(date),
      ?notification.churchName,
    ].join(' · ');
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const .symmetric(horizontal: 18, vertical: 14),
        child: Row(
          spacing: 14,
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: AppColors.primarySubtle,
              child: Icon(NotificationsScreen.iconOf(notification.kind), color: AppColors.primary, size: 20),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 2,
                children: [
                  Text(
                    notification.title,
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.textPrimary),
                  ),
                  if (notification.message.isNotEmpty) Text(notification.message, style: const TextStyle(color: AppColors.textSecondary)),
                  if (details.isNotEmpty) Text(details, style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
                ],
              ),
            ),
            if (onDismiss != null) TextButton(onPressed: onDismiss, child: const Text('Dispensar')),
            FilledButton.tonal(onPressed: onOpen, child: const Text('Abrir')),
          ],
        ),
      ),
    );
  }
}
