import 'package:echurch_core/domain/models/history/church_history.dart';
import 'package:echurch_core/ui/core/theme/theme.dart';
import 'package:echurch_core/ui/history/church_history_view.dart';
import 'package:material_ui/material_ui.dart';

/// A prévia ao lado do formulário: como o texto fica no site e no app hoje (`{anos}` já calculado).
class const HistoryPreviewPanel({super.key, final ChurchHistory? history}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 440,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(left: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          const Padding(
            padding: .fromLTRB(24, 16, 24, 8),
            child: Row(
              spacing: 8,
              children: [
                Icon(Icons.visibility_outlined, size: 18, color: AppColors.textMuted),
                Text(
                  'PRÉVIA',
                  style: TextStyle(color: AppColors.textMuted, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: 0.6),
                ),
              ],
            ),
          ),
          Expanded(
            child: switch (history) {
              final history? => SingleChildScrollView(
                padding: const .fromLTRB(24, 8, 24, 24),
                child: ChurchHistoryView(history: history),
              ),
              null => const Center(
                child: Padding(
                  padding: .all(24),
                  child: Text(
                    'Informe a data de fundação para ver a prévia.',
                    textAlign: .center,
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 13.5),
                  ),
                ),
              ),
            },
          ),
        ],
      ),
    );
  }
}
