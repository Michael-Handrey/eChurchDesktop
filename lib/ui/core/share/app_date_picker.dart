import 'package:material_ui/material_ui.dart';

/// Calendário do app: em português (pelas traduções do `MaterialApp`) e um pouco maior que o padrão, para ler e
/// clicar melhor na tela do computador. Use no lugar de `showDatePicker`.
Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String? helpText,
}) => showDatePicker(
  context: context,
  initialDate: initialDate,
  firstDate: firstDate,
  lastDate: lastDate,
  helpText: helpText,
  builder: (context, child) => Transform.scale(scale: appDatePickerScale, child: child),
);

/// Quanto o calendário cresce em relação ao padrão.
const appDatePickerScale = 1.2;
