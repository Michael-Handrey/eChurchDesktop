import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/domain/models/church/church_details.dart';
import 'package:echurch_desktop/ui/churches/churches_viewmodel.dart';
import 'package:echurch_desktop/ui/churches/form/church_form_viewmodel.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

/// Tela de Igrejas (só Administrador).
class const ChurchesBindings({super.key, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => ChurchesViewModel(repository: context.read(), churchContext: context.read()).initialized(),
    builder: (context, child) => screenBuilder(context),
  );
}

/// Formulário de uma igreja ([church] nulo: cadastro).
class const ChurchFormBindings({super.key, final ChurchDetails? church, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => ChurchFormViewModel(repository: context.read(), lookup: context.read(), members: context.read(), church: church).initialized(),
    builder: (context, child) => screenBuilder(context),
  );
}
