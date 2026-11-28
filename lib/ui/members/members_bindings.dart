import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/ui/dashboard/dashboard_viewmodel.dart';
import 'package:echurch_desktop/ui/members/members_viewmodel.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

/// [initialView]: o que abrir ao criar a tela (lista, cadastros duplicados ou revisão de cônjuges).
class const MembersBindings({super.key, required final WidgetBuilder screenBuilder, final MembersView Function()? initialView}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (context) {
            final viewModel = MembersViewModel(repository: context.read(), churchContext: context.read(), session: context.read()).initialized();
            switch (initialView?.call() ?? MembersView.list) {
              case MembersView.duplicates:
                viewModel.openDuplicates();
              case MembersView.spouseReview:
                viewModel.openSpouseReview();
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
