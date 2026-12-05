import 'package:echurch_core/core/view_model_initializable.dart';
import 'package:echurch_desktop/ui/history/history_viewmodel.dart';
import 'package:flutter/widgets.dart';
import 'package:provider/provider.dart';

/// Secretaria > História da Igreja (Secretaria e Administrador).
class const HistoryBindings({super.key, required final WidgetBuilder screenBuilder}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (context) => HistoryViewModel(repository: context.read()).initialized(),
    builder: (context, child) => screenBuilder(context),
  );
}
