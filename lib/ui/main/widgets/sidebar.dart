import 'package:echurch_core/core/auth/auth_session_notifier.dart';
import 'package:echurch_core/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/dashboard/dashboard_viewmodel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class AppSidebarWidget extends StatelessWidget {
  const AppSidebarWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      decoration: const BoxDecoration(
        color: AppColors.primary,
        border: Border(
          right: BorderSide(
            color: Color(0x26FFFFFF),
            width: 1,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          SidebarBrandWidget(),
          SizedBox(height: 16),
          Expanded(child: SidebarNavListWidget()),
          SidebarLogoutWidget(),
        ],
      ),
    );
  }
}

class SidebarBrandWidget extends StatelessWidget {
  const SidebarBrandWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.sidebarHover, width: 1.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.church_outlined,
              color: AppColors.textOnPrimary,
              size: 26,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: const [
                Text(
                  'eChurch - IMDF',
                  style: TextStyle(
                    color: AppColors.textOnPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Gestão Eclesiátisca',
                  style: TextStyle(
                    color: AppColors.textOnPrimaryMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class SidebarNavListWidget extends StatelessWidget {
  const SidebarNavListWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<DashboardViewModel>();
    final user = context.watch<AuthSessionNotifier>().user;
    final isAdmin = user?.isAdmin ?? false;
    final canSeeMembers = user?.canSeeMembers ?? false;

    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      children: [
        SidebarNavItemWidget(
          icon: Icons.home_outlined,
          label: 'Início',
          isSelected: viewModel.selectedNavItem == 'inicio',
          onTap: () => viewModel.selectNavItem('inicio'),
        ),
        const SizedBox(height: 4),
        SidebarAccordionHeaderWidget(
          icon: Icons.groups_outlined,
          label: 'Secretaria',
          isExpanded: viewModel.isSecretariaExpanded,
          onTap: viewModel.toggleSecretaria,
        ),
        if (viewModel.isSecretariaExpanded) ...[
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
            child: Column(
              children: [
                // Membros e Crianças: o Líder de ministério sozinho não vê (a API também recusa).
                if (canSeeMembers) ...[
                  SidebarSubmenuItemWidget(
                    icon: Icons.person_outline,
                    label: 'Membros',
                    isSelected: viewModel.selectedNavItem == DashboardViewModel.membersNavItem,
                    onTap: () => viewModel.selectNavItem(DashboardViewModel.membersNavItem),
                  ),
                  // Crianças e Adolescentes: só Secretaria e Administrador (a API também recusa).
                  if (user?.canManage ?? false)
                    SidebarSubmenuItemWidget(
                      icon: Icons.face_outlined,
                      label: 'Crianças',
                      isSelected: viewModel.selectedNavItem == DashboardViewModel.childrenNavItem,
                      onTap: () => viewModel.selectNavItem(DashboardViewModel.childrenNavItem),
                    ),
                ],
                SidebarSubmenuItemWidget(
                  icon: Icons.diversity_3_outlined,
                  label: 'Ministérios',
                  isSelected: viewModel.selectedNavItem == DashboardViewModel.ministriesNavItem,
                  onTap: () => viewModel.selectNavItem(DashboardViewModel.ministriesNavItem),
                ),
                // Igrejas: só Administrador (a API também recusa para os demais).
                if (isAdmin)
                  SidebarSubmenuItemWidget(
                    icon: Icons.church_outlined,
                    label: 'Igrejas',
                    isSelected: viewModel.selectedNavItem == DashboardViewModel.churchesNavItem,
                    onTap: () => viewModel.selectNavItem(DashboardViewModel.churchesNavItem),
                  ),
                // História da Igreja (site e app): só Secretaria e Administrador (a API também recusa).
                if (user?.canManage ?? false)
                  SidebarSubmenuItemWidget(
                    icon: Icons.auto_stories_outlined,
                    label: 'História da Igreja',
                    isSelected: viewModel.selectedNavItem == DashboardViewModel.historyNavItem,
                    onTap: () => viewModel.selectNavItem(DashboardViewModel.historyNavItem),
                  ),
                SidebarSubmenuItemWidget(
                  icon: Icons.volunteer_activism_outlined,
                  label: 'Pedido de Oração',
                  isSelected: viewModel.selectedNavItem == DashboardViewModel.prayerRequestsNavItem,
                  onTap: () => viewModel.selectNavItem(DashboardViewModel.prayerRequestsNavItem),
                ),
                SidebarSubmenuItemWidget(
                  icon: Icons.calendar_today_outlined,
                  label: 'Eventos',
                  isSelected: viewModel.selectedNavItem == DashboardViewModel.eventsNavItem,
                  onTap: () => viewModel.selectNavItem(DashboardViewModel.eventsNavItem),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 4),
        // Módulos Futuros (Feature-first roadmap)
        SidebarNavItemWidget(
          icon: Icons.account_balance_wallet_outlined,
          label: 'Financeiro',
          badgeText: 'Em breve',
          isDisabled: true,
          isSelected: false,
          onTap: () {},
        ),
        SidebarNavItemWidget(
          icon: Icons.menu_book_outlined,
          label: 'Pastoral',
          badgeText: 'Em breve',
          isDisabled: true,
          isSelected: false,
          onTap: () {},
        ),
        const SizedBox(height: 4),
        SidebarAccordionHeaderWidget(
          icon: Icons.bar_chart_outlined,
          label: 'Relatórios & Documentos',
          isExpanded: viewModel.isReportsExpanded,
          onTap: viewModel.toggleReports,
        ),
        if (viewModel.isReportsExpanded)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
            child: Column(
              children: [
                // Relatórios, Credenciais (carteirinhas) e Documentos: só Secretaria e Administrador (a API também recusa).
                if (user?.canManage ?? false) ...[
                  SidebarSubmenuItemWidget(
                    icon: Icons.summarize_outlined,
                    label: 'Relatórios',
                    isSelected: viewModel.selectedNavItem == DashboardViewModel.reportsNavItem,
                    onTap: () => viewModel.selectNavItem(DashboardViewModel.reportsNavItem),
                  ),
                  SidebarSubmenuItemWidget(
                    icon: Icons.badge_outlined,
                    label: 'Credenciais',
                    isSelected: viewModel.selectedNavItem == DashboardViewModel.credentialsNavItem,
                    onTap: () => viewModel.selectNavItem(DashboardViewModel.credentialsNavItem),
                  ),
                  SidebarSubmenuItemWidget(
                    icon: Icons.description_outlined,
                    label: 'Documentos',
                    isSelected: viewModel.selectedNavItem == DashboardViewModel.documentsNavItem,
                    onTap: () => viewModel.selectNavItem(DashboardViewModel.documentsNavItem),
                  ),
                ],
              ],
            ),
          ),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 14),
          child: Divider(
            color: AppColors.sidebarHover,
            height: 1,
            thickness: 1,
          ),
        ),
        const SizedBox(height: 8),
        SidebarAccordionHeaderWidget(
          icon: Icons.settings_outlined,
          label: 'Configurações',
          isExpanded: viewModel.isSettingsExpanded,
          onTap: viewModel.toggleSettings,
        ),
        if (viewModel.isSettingsExpanded)
          Padding(
            padding: const EdgeInsets.only(left: 12, top: 4, bottom: 4),
            child: Column(
              children: [
                SidebarSubmenuItemWidget(
                  icon: Icons.tune_outlined,
                  label: 'Geral',
                  isSelected: viewModel.selectedNavItem == DashboardViewModel.generalNavItem,
                  onTap: () => viewModel.selectNavItem(DashboardViewModel.generalNavItem),
                ),
                // Só administrador: a API também recusa (403) para os demais.
                if (isAdmin)
                  SidebarSubmenuItemWidget(
                    icon: Icons.manage_accounts_outlined,
                    label: 'Usuários e acesso',
                    isSelected: viewModel.selectedNavItem == DashboardViewModel.usersNavItem,
                    onTap: () => viewModel.selectNavItem(DashboardViewModel.usersNavItem),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class SidebarNavItemWidget extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final String? badgeText;
  final bool isDisabled;

  const SidebarNavItemWidget({
    super.key,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badgeText,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDisabled ? AppColors.textOnPrimaryMuted.withValues(alpha: 0.6) : (isSelected ? AppColors.textOnPrimary : AppColors.textOnPrimaryMuted);

    final iconColor = isDisabled ? AppColors.textOnPrimaryMuted.withValues(alpha: 0.5) : (isSelected ? AppColors.textOnPrimary : AppColors.textOnPrimaryMuted);

    return Material(
      color: isSelected ? AppColors.sidebarActive : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: isDisabled ? null : onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: isDisabled ? Colors.transparent : AppColors.sidebarHover,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: textColor,
                    fontSize: 14,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: AppColors.sidebarHover,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: AppColors.textOnPrimaryMuted.withValues(alpha: 0.2),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    badgeText!,
                    style: TextStyle(
                      color: AppColors.textOnPrimaryMuted.withValues(alpha: 0.8),
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.3,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class SidebarAccordionHeaderWidget extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isExpanded;
  final VoidCallback onTap;

  const SidebarAccordionHeaderWidget({
    super.key,
    required this.icon,
    required this.label,
    required this.isExpanded,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: AppColors.sidebarHover,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              Icon(icon, color: AppColors.textOnPrimary, size: 20),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textOnPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Icon(
                isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                color: AppColors.textOnPrimaryMuted,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SidebarSubmenuItemWidget extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  /// Etiqueta à direita (ex.: "Em breve"), como nos itens principais.
  final String? badgeText;

  /// Item ainda sem tela: aparece apagado e não abre nada.
  final bool isDisabled;

  const SidebarSubmenuItemWidget({
    super.key,
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.badgeText,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = isDisabled ? AppColors.textOnPrimaryMuted.withValues(alpha: 0.5) : (isSelected ? AppColors.textOnPrimary : AppColors.textOnPrimaryMuted);
    return Material(
      color: isSelected ? AppColors.sidebarActive : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: isDisabled ? null : onTap,
        borderRadius: BorderRadius.circular(10),
        hoverColor: isDisabled ? Colors.transparent : AppColors.sidebarHover,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9.5),
          child: Row(
            children: [
              Icon(icon, color: color, size: 19),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 13.5,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (badgeText != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                  decoration: BoxDecoration(
                    color: AppColors.sidebarHover,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: AppColors.textOnPrimaryMuted.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    badgeText!,
                    style: TextStyle(color: AppColors.textOnPrimaryMuted.withValues(alpha: 0.8), fontSize: 10, fontWeight: FontWeight.w500, letterSpacing: 0.3),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Sair" fixo no rodapé do menu, separado da navegação.
class SidebarLogoutWidget extends StatelessWidget {
  const SidebarLogoutWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Divider(color: AppColors.sidebarHover, height: 1, thickness: 1),
          const SizedBox(height: 8),
          SidebarNavItemWidget(
            icon: Icons.logout_outlined,
            label: 'Sair',
            isSelected: false,
            // O redirect do router leva ao login quando a sessão é encerrada.
            onTap: context.read<AuthSessionNotifier>().logout,
          ),
        ],
      ),
    );
  }
}
