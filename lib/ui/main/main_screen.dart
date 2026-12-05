import 'package:echurch_desktop/ui/documents/documents_screen.dart';
import 'package:echurch_desktop/ui/events/events_screen.dart';
import 'package:echurch_desktop/ui/history/history_bindings.dart';
import 'package:echurch_desktop/ui/history/history_screen.dart';
import 'package:echurch_desktop/ui/reports/reports_screen.dart';
import 'package:echurch_desktop/ui/members/credentials/credentials_screen.dart';
import 'package:echurch_desktop/ui/settings/general_screen.dart';
import 'package:echurch_core/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/ui/children/children_screen.dart';
import 'package:echurch_desktop/ui/churches/churches_bindings.dart';
import 'package:echurch_desktop/ui/churches/churches_screen.dart';
import 'package:echurch_desktop/ui/notifications/notifications_screen.dart';
import 'package:echurch_desktop/ui/dashboard/dashboard_screen.dart';
import 'package:echurch_core/core/view_model_initializable.dart';
import 'package:echurch_desktop/ui/dashboard/dashboard_viewmodel.dart';
import 'package:echurch_desktop/ui/dashboard/home_viewmodel.dart';
import 'package:echurch_desktop/ui/main/widgets/sidebar.dart';
import 'package:echurch_desktop/ui/members/members_bindings.dart';
import 'package:echurch_desktop/ui/members/members_screen.dart';
import 'package:echurch_desktop/ui/ministries/ministries_screen.dart';
import 'package:echurch_desktop/ui/prayer_requests/prayer_requests_bindings.dart';
import 'package:echurch_desktop/ui/prayer_requests/prayer_requests_screen.dart';
import 'package:echurch_desktop/ui/main/widgets/top_header.dart';
import 'package:echurch_desktop/ui/users/users_bindings.dart';
import 'package:echurch_desktop/ui/users/users_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class MainScreen extends StatelessWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          const AppSidebarWidget(),
          Expanded(
            child: Column(
              children: [
                const TopHeaderWidget(),
                const Expanded(child: _MainContent()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Conteúdo conforme o item da sidebar. A tela de usuários só abre para administrador, e a de membros
/// para quem pode ver membros (a API também recusa para os demais).
class const _MainContent() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final selected = context.watch<DashboardViewModel>().selectedNavItem;
    final user = context.watch<AuthSessionNotifier>().user;
    final isAdmin = user?.isAdmin ?? false;
    final canSeeMembers = user?.canSeeMembers ?? false;

    if (selected == DashboardViewModel.usersNavItem && isAdmin) {
      return UsersBindings(
        screenBuilder: (context) => UsersScreen(viewModel: context.read(), groupsViewModel: context.read()),
      );
    }
    if (selected == DashboardViewModel.credentialsNavItem && (user?.canManage ?? false)) {
      return CredentialsBindings(screenBuilder: (context) => CredentialsScreen(viewModel: context.read()));
    }
    if (selected == DashboardViewModel.reportsNavItem && (user?.canManage ?? false)) {
      return ReportsBindings(screenBuilder: (context) => ReportsScreen(viewModel: context.read()));
    }
    if (selected == DashboardViewModel.eventsNavItem) {
      return EventsBindings(screenBuilder: (context) => EventsScreen(viewModel: context.read()));
    }
    if (selected == DashboardViewModel.documentsNavItem && (user?.canManage ?? false)) {
      return DocumentsBindings(screenBuilder: (context) => DocumentsScreen(viewModel: context.read()));
    }
    if (selected == DashboardViewModel.generalNavItem) {
      return GeneralBindings(screenBuilder: (context) => GeneralScreen(viewModel: context.read()));
    }
    if (selected == DashboardViewModel.historyNavItem && (user?.canManage ?? false)) {
      return HistoryBindings(screenBuilder: (context) => HistoryScreen(viewModel: context.read()));
    }
    if (selected == DashboardViewModel.churchesNavItem && isAdmin) {
      return ChurchesBindings(screenBuilder: (context) => ChurchesScreen(viewModel: context.read()));
    }
    if (selected == DashboardViewModel.membersNavItem && canSeeMembers) {
      return MembersBindings(
        start: context.read<DashboardViewModel>().takeMembersStart,
        screenBuilder: (context) => MembersScreen(viewModel: context.read()),
      );
    }
    if (selected == DashboardViewModel.notificationsNavItem && (user?.canManage ?? false)) {
      return NotificationsScreen(viewModel: context.read(), canOpenChurches: isAdmin);
    }
    if (selected == DashboardViewModel.childrenNavItem && (user?.canManage ?? false)) {
      return ChildrenBindings(screenBuilder: (context) => ChildrenScreen(viewModel: context.read()));
    }
    if (selected == DashboardViewModel.ministriesNavItem) {
      return MinistriesBindings(screenBuilder: (context) => MinistriesScreen(viewModel: context.read()));
    }
    if (selected == DashboardViewModel.prayerRequestsNavItem) {
      return PrayerRequestsBindings(screenBuilder: (context) => PrayerRequestsScreen(viewModel: context.read()));
    }
    // Líder de ministério sozinho: tela inicial só com as boas-vindas (sem os números nem os membros).
    if (!canSeeMembers) return const DashboardScreen(showChurchData: false);
    // Tela inicial: os dados são buscados de novo cada vez que ela abre (e quando a igreja muda).
    return ChangeNotifierProvider(
      create: (context) => HomeViewModel(repository: context.read(), churchContext: context.read()).initialized(),
      child: const DashboardScreen(),
    );
  }
}
