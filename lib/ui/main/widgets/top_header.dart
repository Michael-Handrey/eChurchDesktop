import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/church/church_context_notifier.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/services/local/document_folder.dart';
import 'package:echurch_desktop/ui/core/share/error_messages.dart';
import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/dashboard/dashboard_viewmodel.dart';
import 'package:echurch_desktop/ui/notifications/notifications_viewmodel.dart';
import 'package:echurch_desktop/ui/main/widgets/member_quick_search.dart';
import 'package:echurch_desktop/ui/main/widgets/user_menu.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class TopHeaderWidget extends StatelessWidget {
  const TopHeaderWidget({super.key});

  /// Abaixo desta largura, o usuário aparece só como avatar.
  static const compactWidth = 1000.0;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 64,
      color: AppColors.primary,
      padding: const EdgeInsets.symmetric(horizontal: 28),
      // Tela estreita (notebook com zoom, janela pequena): o usuário vira só o avatar, para a busca caber.
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < compactWidth;
          // Busca rápida de membros: só quem vê membros (o Líder de ministério sozinho não).
          final canSeeMembers = context.watch<AuthSessionNotifier>().user?.canSeeMembers ?? false;
          return Row(
            children: [
              Expanded(child: canSeeMembers ? const MemberQuickSearchWidget() : const SizedBox.shrink()),
              SizedBox(width: compact ? 12 : 24),
              const DocumentsFolderButtonWidget(),
              const NotificationBadgeWidget(),
              SizedBox(width: compact ? 8 : 20),
              // Largura máxima (o nome corta com "…"); sem Flexible, para não dividir a sobra com a busca
              // e o usuário continuar encostado à direita.
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: compact ? 180 : 280),
                child: const ChurchSelectorWidget(),
              ),
              SizedBox(width: compact ? 8 : 16),
              const SizedBox(height: 32, child: VerticalDivider(color: AppColors.searchBarBorder, width: 1, thickness: 1)),
              SizedBox(width: compact ? 8 : 16),
              UserMenuWidget(compact: compact),
            ],
          );
        },
      ),
    );
  }
}

/// Abre a pasta dos documentos (os PDFs gerados pelo app) no Explorador; só para quem gera documentos
/// (Secretaria e Administrador). A pasta é a padrão ou a escolhida em Configurações > Geral.
class DocumentsFolderButtonWidget extends StatelessWidget {
  const DocumentsFolderButtonWidget({super.key});

  Future<void> _open(BuildContext context, DocumentFolder folder) async {
    final messenger = ScaffoldMessenger.of(context);
    final result = await folder.open();
    if (result case Error(:final error)) messenger.showSnackBar(SnackBar(content: Text(ErrorMessages.of(error))));
  }

  @override
  Widget build(BuildContext context) {
    final canManage = context.watch<AuthSessionNotifier>().user?.canManage ?? false;
    final folder = context.read<DocumentFolder?>();
    if (!canManage || folder == null) return const SizedBox.shrink();
    return IconButton(
      key: const ValueKey('documents-folder-button'),
      tooltip: 'Abrir a pasta dos documentos (PDFs gerados)',
      onPressed: () => _open(context, folder),
      icon: const Icon(Icons.folder_open_outlined, color: AppColors.textOnPrimary, size: 22),
    );
  }
}

/// Sino das notificações (Secretaria e Administrador): o número de avisos e, ao clicar, a tela "Notificações".
class NotificationBadgeWidget extends StatelessWidget {
  const NotificationBadgeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final notifications = context.watch<NotificationsViewModel>();
    if (!notifications.enabled) return const SizedBox.shrink();
    final count = notifications.count;
    return IconButton(
      key: const ValueKey('notifications-bell'),
      onPressed: () => context.read<DashboardViewModel>().selectNavItem(DashboardViewModel.notificationsNavItem),
      tooltip: count == 0
          ? 'Notificações'
          : count == 1
          ? '1 notificação'
          : '$count notificações',
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text(count > 99 ? '99+' : '$count'),
        backgroundColor: AppColors.error,
        child: const Icon(Icons.notifications_none_outlined, color: AppColors.textOnPrimary, size: 22),
      ),
    );
  }
}

/// Igreja em uso. Administrador e secretaria da sede escolhem entre sede e filiais; os demais veem a própria igreja.
class ChurchSelectorWidget extends StatelessWidget {
  const ChurchSelectorWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final churchContext = context.watch<ChurchContextNotifier>();
    final selected = churchContext.selected;

    final label = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.church_outlined, color: AppColors.textOnPrimaryMuted, size: 18),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              selected?.name ?? '—',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textOnPrimary, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          if (churchContext.canSwitch) ...[
            const SizedBox(width: 6),
            const Icon(Icons.keyboard_arrow_down, color: AppColors.textOnPrimary, size: 18),
          ],
        ],
      ),
    );

    if (!churchContext.canSwitch) {
      return Tooltip(message: 'Sua igreja', child: label);
    }

    return PopupMenuButton<int>(
      tooltip: 'Trocar a igreja em uso',
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      onSelected: churchContext.select,
      itemBuilder: (context) => [
        for (final church in churchContext.churches)
          CheckedPopupMenuItem(
            value: church.id,
            checked: church.id == selected?.id,
            child: Text(church.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      child: label,
    );
  }
}
