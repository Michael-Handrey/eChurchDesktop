import 'package:echurch_desktop/domain/models/church/church_summary.dart';

import 'dart:async';

import 'package:echurch_desktop/core/church/church_context_notifier.dart';
import 'package:echurch_desktop/core/command.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/core/view_model_initializable.dart';
import 'package:echurch_desktop/data/repositories/credential/credential_repository.dart';
import 'package:echurch_desktop/data/services/local/document_files.dart';
import 'package:echurch_desktop/domain/models/member/credential.dart';
import 'package:flutter/foundation.dart';

/// Aba: só as pendentes (nunca impressas) ou todas (para reimprimir).
enum CredentialTab { pending, all }

/// Credenciais (carteirinhas) da igreja em uso (Secretaria/Administrador): escolhe os membros e imprime (o PDF é
/// gravado em Documentos\eChurch\Credenciais e aberto). Quem não pode ser impresso (sem CPF, sem RG, sem nascimento, abaixo
/// da idade de Tornar membro) aparece com o alerta e não pode ser marcado.
class CredentialsViewModel({
  required final CredentialRepository _repository,
  required final DocumentFiles _documents,
  required final ChurchContextNotifier _churchContext,
  final DateTime Function() _now = DateTime.now,
}) extends ChangeNotifier implements ViewModelInitializable {
  final _log = AppLogger('CredentialsViewModel');

  late final load = Command0<void>(_load);

  /// Imprime os marcados; devolve o caminho do PDF gravado.
  late final print = Command0<String>(_print);

  var _rows = const <CredentialRow>[];
  var _tab = CredentialTab.pending;
  var _search = '';
  final _selected = <int>{};

  /// Filtro por igreja: começa na igreja em uso (barra superior); nulo = todas as que o usuário alcança.
  late int? _churchId = _churchContext.selected?.id;

  @override
  void init() => load.execute();

  int? get churchId => _churchId;

  /// As igrejas do filtro (as ativas que o usuário alcança); vazio = só uma, sem filtro para mostrar.
  List<ChurchSummary> get churches => _churchContext.churches;
  bool get canFilterChurch => _churchContext.churches.length > 1;

  void setChurch(int? churchId) {
    if (churchId == _churchId) return;
    _churchId = churchId;
    _selected.clear();
    load.execute();
  }

  CredentialTab get tab => _tab;
  String get search => _search;
  Set<int> get selected => Set.unmodifiable(_selected);

  /// As da aba, filtradas pela busca no nome.
  List<CredentialRow> get rows {
    final term = _search.trim().toLowerCase();
    return [
      for (final row in _rows)
        if (term.isEmpty || row.name.toLowerCase().contains(term)) row,
    ];
  }

  /// Quantas da lista não podem ser impressas (para o aviso).
  int get blockedCount => _rows.where((row) => !row.canPrint).length;

  bool get canPrint => _selected.isNotEmpty && !print.running;

  /// Nome da igreja do filtro; nulo em "Todas as igrejas".
  String? get churchName => _churchContext.churches.where((church) => church.id == _churchId).firstOrNull?.name;

  /// Caixa do título: todas as que podem ser impressas marcadas (true), nenhuma (false) ou algumas (nulo).
  bool? get allSelection {
    final printable = [
      for (final row in rows)
        if (row.canPrint) row.id,
    ];
    if (printable.isEmpty) return false;
    final marked = printable.where(_selected.contains).length;
    return marked == 0 ? false : (marked == printable.length ? true : null);
  }

  /// Todas as que podem ser impressas, na lista filtrada, estão marcadas.
  bool get allSelected {
    final printable = rows.where((row) => row.canPrint);
    return printable.isNotEmpty && printable.every((row) => _selected.contains(row.id));
  }

  void setTab(CredentialTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    _selected.clear();
    load.execute();
  }

  void setSearch(String value) {
    if (value == _search) return;
    _search = value;
    notifyListeners();
  }

  void toggle(CredentialRow row, bool selected) {
    if (!row.canPrint) return;
    selected ? _selected.add(row.id) : _selected.remove(row.id);
    notifyListeners();
  }

  /// Marca (ou desmarca) todas as que podem ser impressas na lista filtrada.
  void toggleAll(bool selected) {
    final ids = [
      for (final row in rows)
        if (row.canPrint) row.id,
    ];
    selected ? _selected.addAll(ids) : _selected.removeAll(ids);
    notifyListeners();
  }

  Future<Result<void>> _load() async {
    try {
      switch (await _repository.list(churchId: _churchId, onlyPending: _tab == CredentialTab.pending)) {
        case Ok<List<CredentialRow>>(:final value):
          _rows = value;
          _selected.removeWhere((id) => !value.any((row) => row.id == id && row.canPrint));
          return Result.done;
        case Error<List<CredentialRow>>(:final error):
          _log.error('Falha ao carregar as carteirinhas', error: error, stackTrace: error.stackTrace);
          return Result.error(error);
      }
    } finally {
      notifyListeners();
    }
  }

  Future<Result<String>> _print() async {
    final ids = [
      for (final row in _rows)
        if (_selected.contains(row.id)) row.id,
    ];
    if (ids.isEmpty) return Result.ok('');
    switch (await _repository.print(ids)) {
      case Ok(:final value):
        final now = _now();
        String two(int n) => n.toString().padLeft(2, '0');
        final name = 'credenciais-${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}${two(now.second)}.pdf';
        final saved = await _documents.saveAndOpen(folder: 'Credenciais', name: name, bytes: value);
        _log.info('Carteirinhas impressas: ${ids.length}');
        _selected.clear();
        unawaited(load.execute());
        if (saved case Error(:final error)) _log.error('Falha ao gravar o PDF das carteirinhas', error: error, stackTrace: error.stackTrace);
        return saved;
      case Error(:final error):
        _log.error('Falha ao imprimir as carteirinhas', error: error, stackTrace: error.stackTrace);
        notifyListeners();
        return Result.error(error);
    }
  }

  @override
  void dispose() {
    load.dispose();
    print.dispose();
    super.dispose();
  }
}
