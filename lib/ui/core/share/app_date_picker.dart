import 'package:echurch_desktop/ui/core/theme/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Calendário do app (no lugar do `showDatePicker`): em português, no visual dos outros diálogos (fundo branco, título
/// inteiro, data por extenso, Cancelar/Confirmar) e maior que o padrão. Devolve a data escolhida ou nulo.
Future<DateTime?> showAppDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String? helpText,
}) => showDialog<DateTime>(
  context: context,
  builder: (_) => AppDatePickerDialog(initialDate: initialDate, firstDate: firstDate, lastDate: lastDate, title: helpText ?? 'Escolha a data'),
);

/// A janela do calendário (ver [showAppDatePicker]).
class const AppDatePickerDialog({
  super.key,
  required final DateTime initialDate,
  required final DateTime firstDate,
  required final DateTime lastDate,
  required final String title,
}) extends StatefulWidget {
  /// Largura da janela: os dias ficam maiores que no calendário padrão.
  static const width = 420.0;

  @override
  State<AppDatePickerDialog> createState() => _AppDatePickerDialogState();
}

class _AppDatePickerDialogState extends State<AppDatePickerDialog> {
  late DateTime _date = DateUtils.dateOnly(widget.initialDate);

  @override
  Widget build(BuildContext context) {
    final localizations = MaterialLocalizations.of(context);
    return Dialog(
      backgroundColor: AppColors.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: SizedBox(
        width: AppDatePickerDialog.width,
        child: Column(
          mainAxisSize: .min,
          crossAxisAlignment: .stretch,
          children: [
            Padding(
              padding: const .fromLTRB(24, 20, 24, 12),
              child: Column(
                crossAxisAlignment: .start,
                spacing: 4,
                children: [
                  Text(
                    widget.title,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    localizations.formatFullDate(_date),
                    key: const ValueKey('app-date-picker-selected'),
                    style: const TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const .symmetric(horizontal: 12),
              child: CalendarDatePicker(
                initialDate: _date,
                firstDate: widget.firstDate,
                lastDate: widget.lastDate,
                onDateChanged: (date) => setState(() => _date = DateUtils.dateOnly(date)),
              ),
            ),
            const Divider(height: 1, color: AppColors.border),
            Padding(
              padding: const .fromLTRB(24, 12, 24, 16),
              child: Row(
                mainAxisAlignment: .end,
                spacing: 8,
                children: [
                  TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Cancelar')),
                  FilledButton(onPressed: () => Navigator.of(context).pop(_date), child: const Text('Confirmar')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
