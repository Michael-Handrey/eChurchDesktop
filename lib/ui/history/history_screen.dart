import 'package:echurch_core/core/result.dart';
import 'package:echurch_core/domain/models/history/church_history.dart';
import 'package:echurch_core/ui/core/share/app_error_banner.dart';
import 'package:echurch_core/ui/core/share/error_messages.dart';
import 'package:echurch_core/ui/core/theme/theme.dart';
import 'package:echurch_desktop/ui/core/share/confirm_dialog.dart';
import 'package:echurch_desktop/ui/history/history_viewmodel.dart';
import 'package:echurch_desktop/ui/history/widgets/history_form.dart';
import 'package:echurch_desktop/ui/history/widgets/history_preview_panel.dart';
import 'package:material_ui/material_ui.dart';

/// Secretaria > História da Igreja: o formulário à esquerda e, à direita, a prévia de como fica no site e no app.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, required this.viewModel});

  final HistoryViewModel viewModel;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  HistoryViewModel get _viewModel => widget.viewModel;

  Future<void> _save() async {
    await _viewModel.save.execute();
    final result = _viewModel.save.result;
    _viewModel.save.clearResult();
    if (!mounted) return;
    final message = switch (result) {
      Ok<ChurchHistoryDraft>() => 'História salva. O site e o app já mostram o texto novo.',
      Error<ChurchHistoryDraft>(:final error) => ErrorMessages.of(error),
      null => null,
    };
    if (message != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _discard() async {
    final confirmed = await ConfirmDialog.show(
      context,
      icon: Icons.undo,
      title: 'Desfazer as alterações?',
      message: 'O texto volta a ser o que está gravado.',
      confirmLabel: 'Desfazer',
    );
    if (confirmed) _viewModel.discard();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([_viewModel, _viewModel.load, _viewModel.save]),
      builder: (context, _) {
        if (!_viewModel.loaded) {
          return _HistoryLoading(
            error: switch (_viewModel.load.result) {
              Error(:final error) => ErrorMessages.of(error),
              _ => null,
            },
            loading: _viewModel.load.running,
            onRetry: _viewModel.load.execute,
          );
        }
        return Container(
          color: AppColors.background,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              _HistoryHeader(viewModel: _viewModel, onSave: _save, onDiscard: _discard),
              Expanded(
                child: Row(
                  crossAxisAlignment: .stretch,
                  children: [
                    Expanded(child: HistoryForm(viewModel: _viewModel)),
                    HistoryPreviewPanel(history: _viewModel.preview),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Título, quem alterou por último e os botões Desfazer/Salvar.
class const _HistoryHeader({required final HistoryViewModel viewModel, required final VoidCallback onSave, required final VoidCallback onDiscard}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final saving = viewModel.save.running;
    return Container(
      padding: const .symmetric(horizontal: 28, vertical: 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              spacing: 2,
              children: [
                const Text(
                  'História da Igreja',
                  style: TextStyle(color: AppColors.textPrimary, fontSize: 20, fontWeight: FontWeight.w800),
                ),
                Text(
                  viewModel.lastChange ?? (viewModel.draft.exists ? 'Aparece no site e no app da igreja.' : 'Ainda não cadastrada: preencha e salve para aparecer no site e no app.'),
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              ],
            ),
          ),
          if (viewModel.hasChanges) TextButton.icon(onPressed: saving ? null : onDiscard, icon: const Icon(Icons.undo, size: 18), label: const Text('Desfazer')),
          FilledButton.icon(
            onPressed: saving || !viewModel.hasChanges ? null : onSave,
            icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.textOnPrimary)) : const Icon(Icons.check, size: 18),
            label: const Text('Salvar'),
          ),
        ],
      ),
    );
  }
}

/// Carregando, ou o erro da carga com "Tentar de novo".
class const _HistoryLoading({required final bool loading, final String? error, required final VoidCallback onRetry}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (loading || error == null) return const Center(child: CircularProgressIndicator());
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Column(
          mainAxisSize: .min,
          spacing: 16,
          children: [
            AppErrorBanner(message: error!),
            OutlinedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh, size: 18), label: const Text('Tentar de novo')),
          ],
        ),
      ),
    );
  }
}
