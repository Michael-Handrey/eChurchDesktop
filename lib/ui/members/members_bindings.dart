import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/ui/dashboard/dashboard_viewmodel.dart';
import 'package:echurch_desktop/ui/members/members_viewmodel.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

/// [start]: o que abrir ao criar a tela (lista, cadastros duplicados, revisão de cônjuges ou cadastro novo já preenchido).
class const MembersBindings({super.key, required final WidgetBuilder screenBuilder, final MembersStart Function()? start}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) {
            final viewModel = MembersViewModel(
              repository: context.read(),
              churchContext: context.read(),
              session: context.read(),
              systemRules: context.read(),
              reports: context.read(),
              documents: context.read(),
            ).initialized();
            final opening = start?.call() ?? (view: MembersView.list, draft: null);
            switch (opening.view) {
              case MembersView.duplicates:
                viewModel.openDuplicates();
              case MembersView.spouseReview:
                viewModel.openSpouseReview();
              case MembersView.newMember:
                viewModel.openNew(prefill: opening.draft);
              case MembersView.list:
            }
            return viewModel;
          },
        ),
      ],
      builder: (context, child) => screenBuilder(context),
    );
  }
}
