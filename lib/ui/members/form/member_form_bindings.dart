import 'package:echurch_desktop/core/auth/auth_session_notifier.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/domain/models/member/member_form.dart';
import 'package:echurch_desktop/ui/members/form/member_form_viewmodel.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

/// Formulário de membro: [memberId] nulo cadastra; com id, edita.
/// [initialDraft]: cadastro novo já preenchido ("Tornar membro").
class const MemberFormBindings({super.key, final int? memberId, final MemberDraft? initialDraft, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) => MemberFormViewModel(
            members: context.read(),
            lookup: context.read(),
            churchContext: context.read(),
            systemRules: context.read(),
            memberId: memberId,
            initialDraft: initialDraft,
            reports: context.read(),
            documents: context.read(),
            canPrintRecord: context.read<AuthSessionNotifier?>()?.user?.canManage ?? false,
          ).initialized(),
        ),
      ],
      builder: (context, child) => screenBuilder(context),
    );
  }
}
