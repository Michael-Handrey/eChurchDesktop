import 'package:echurch_core/core/command.dart';
import 'package:echurch_core/core/exceptions/app_exception.dart';
import 'package:echurch_core/core/logging/app_logger.dart';
import 'package:echurch_core/core/result.dart';
import 'package:echurch_core/core/view_model_initializable.dart';
import 'package:echurch_core/data/repositories/history/church_history_repository.dart';
import 'package:echurch_core/domain/models/history/church_history.dart';
import 'package:flutter/foundation.dart';

/// Cadastro da História da Igreja (o "Quem Somos" do site e o Início do app). Os campos de texto guardam o próprio
/// texto e avisam cada mudança; quando o rascunho muda por fora (carregar, salvar, desfazer), [revision] aumenta e a
/// tela recria os campos. Parágrafos e cartões têm uma chave cada ([paragraphKeys], [pillarKeys]) para os campos
/// acompanharem o item ao mudar de posição. Os erros aparecem depois da primeira tentativa de salvar (ou vindos da API).
class HistoryViewModel({
  required final ChurchHistoryRepository _repository,

  /// Hoje (testes fixam a data): a prévia troca `{anos}` por ela.
  final DateTime Function() _today = DateTime.now,
}) extends ChangeNotifier implements ViewModelInitializable {
  final _log = AppLogger('HistoryViewModel');

  late final load = Command0<ChurchHistoryDraft>(_load);
  late final save = Command0<ChurchHistoryDraft>(_save);

  var _draft = const ChurchHistoryDraft();
  var _initial = const ChurchHistoryDraft();
  var _loaded = false;
  var _revision = 0;
  var _paragraphKeys = <int>[];
  var _pillarKeys = <int>[];
  var _nextKey = 0;
  var _errors = const <String, String>{};
  var _serverErrors = const <String, String>{};
  var _submitted = false;

  @override
  void init() => load.execute();

  ChurchHistoryDraft get draft => _draft;
  bool get loaded => _loaded;
  bool get hasChanges => _draft != _initial;
  int get revision => _revision;
  List<int> get paragraphKeys => List.unmodifiable(_paragraphKeys);
  List<int> get pillarKeys => List.unmodifiable(_pillarKeys);
  bool get canAddParagraph => _draft.paragraphs.length < ChurchHistoryDraft.maxParagraphs;
  bool get canAddPillar => _draft.pillars.length < ChurchHistoryDraft.maxPillars;

  /// "Alterada por Maria Silva em 05/12/2026 às 14:30"; nulo se nunca foi gravada pelo sistema.
  String? get lastChange {
    final at = _initial.updatedAt;
    if (at == null) return null;
    String two(int value) => value.toString().padLeft(2, '0');
    final by = _initial.updatedBy == null ? '' : ' por ${_initial.updatedBy}';
    return 'Alterada$by em ${two(at.day)}/${two(at.month)}/${at.year} às ${two(at.hour)}:${two(at.minute)}';
  }

  /// Como vai aparecer hoje; nulo enquanto falta a data de fundação.
  ChurchHistory? get preview => _draft.preview(_today());

  String? errorOf(String field) => _errors[field];
  Map<String, String> get errors => _errors;

  /// Muda o rascunho. [field]: o campo mexido (apaga o erro que veio da API para ele).
  void update(ChurchHistoryDraft Function(ChurchHistoryDraft draft) change, {String? field}) {
    _draft = change(_draft);
    if (field != null) _serverErrors = {..._serverErrors}..remove(field);
    _refreshErrors();
    notifyListeners();
  }

  void setParagraph(int index, String text) {
    update((draft) => draft.copyWith(paragraphs: [...draft.paragraphs]..[index] = text), field: 'paragraphs[$index]');
  }

  void addParagraph() {
    if (!canAddParagraph) return;
    _paragraphKeys = [..._paragraphKeys, _nextKey++];
    _changeList(() => _draft.copyWith(paragraphs: [..._draft.paragraphs, '']));
  }

  void removeParagraph(int index) {
    _paragraphKeys = [..._paragraphKeys]..removeAt(index);
    _changeList(() => _draft.copyWith(paragraphs: [..._draft.paragraphs]..removeAt(index)));
  }

  /// Sobe ([offset] -1) ou desce (+1) o parágrafo.
  void moveParagraph(int index, int offset) {
    final target = index + offset;
    if (target < 0 || target >= _draft.paragraphs.length) return;
    _paragraphKeys = _swap(_paragraphKeys, index, target);
    _changeList(() => _draft.copyWith(paragraphs: _swap(_draft.paragraphs, index, target)));
  }

  /// Muda um cartão; [field] é o nome do campo no cartão (`tag`, `title`, `text`, `icon`).
  void setPillar(int index, HistoryPillar Function(HistoryPillar pillar) change, {required String field}) {
    update((draft) => draft.copyWith(pillars: [...draft.pillars]..[index] = change(draft.pillars[index])), field: 'pillars[$index].$field');
  }

  void addPillar() {
    if (!canAddPillar) return;
    _pillarKeys = [..._pillarKeys, _nextKey++];
    _changeList(
      () => _draft.copyWith(
        pillars: [
          ..._draft.pillars,
          const HistoryPillar(icon: HistoryPillarIcon.church, tag: '', title: '', text: ''),
        ],
      ),
    );
  }

  void removePillar(int index) {
    _pillarKeys = [..._pillarKeys]..removeAt(index);
    _changeList(() => _draft.copyWith(pillars: [..._draft.pillars]..removeAt(index)));
  }

  void movePillar(int index, int offset) {
    final target = index + offset;
    if (target < 0 || target >= _draft.pillars.length) return;
    _pillarKeys = _swap(_pillarKeys, index, target);
    _changeList(() => _draft.copyWith(pillars: _swap(_draft.pillars, index, target)));
  }

  /// Volta ao que está gravado.
  void discard() {
    _reset(_initial);
    notifyListeners();
  }

  /// Os erros da API por posição deixam de valer quando a lista muda.
  void _changeList(ChurchHistoryDraft Function() change) {
    _draft = change();
    _serverErrors = {..._serverErrors}..removeWhere((key, _) => key.startsWith('paragraphs') || key.startsWith('pillars'));
    _refreshErrors();
    notifyListeners();
  }

  static List<T> _swap<T>(List<T> items, int a, int b) {
    final copy = [...items];
    final item = copy[a];
    copy[a] = copy[b];
    copy[b] = item;
    return copy;
  }

  void _reset(ChurchHistoryDraft draft) {
    _draft = draft;
    _initial = draft;
    _paragraphKeys = [for (final _ in draft.paragraphs) _nextKey++];
    _pillarKeys = [for (final _ in draft.pillars) _nextKey++];
    _submitted = false;
    _serverErrors = const {};
    _errors = const {};
    _revision++;
  }

  void _refreshErrors() {
    _errors = _submitted ? {..._validate(_draft, _today()), ..._serverErrors} : _serverErrors;
  }

  Future<Result<ChurchHistoryDraft>> _load() async {
    final result = await _repository.load();
    switch (result) {
      case Ok<ChurchHistoryDraft>(:final value):
        _reset(value);
        _loaded = true;
      case Error<ChurchHistoryDraft>(:final error):
        _log.error('Falha ao carregar a História da Igreja', error: error, stackTrace: error.stackTrace);
    }
    notifyListeners();
    return result;
  }

  Future<Result<ChurchHistoryDraft>> _save() async {
    _submitted = true;
    _serverErrors = const {};
    _refreshErrors();
    if (_errors.isNotEmpty) {
      notifyListeners();
      return Result.error(ValidationException('Revise os campos destacados.', fields: _errors));
    }
    final result = await _repository.save(_draft);
    switch (result) {
      case Ok<ChurchHistoryDraft>(:final value):
        _log.info('História da Igreja salva: ${value.paragraphs.length} parágrafo(s), ${value.pillars.length} cartão(ões)');
        _reset(value);
      case Error<ChurchHistoryDraft>(:final error):
        _log.error('Falha ao salvar a História da Igreja', error: error, stackTrace: error.stackTrace);
        if (error case ValidationException(:final fields) when fields.isNotEmpty) {
          _serverErrors = fields;
          _refreshErrors();
        }
    }
    notifyListeners();
    return result;
  }

  /// As mesmas regras da API (que confere de novo).
  static Map<String, String> _validate(ChurchHistoryDraft draft, DateTime today) {
    final errors = <String, String>{};
    void text(String field, String value, int max, String missing) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) {
        errors[field] = missing;
      } else if (trimmed.length > max) {
        errors[field] = 'Até $max caracteres (tem ${trimmed.length})';
      }
    }

    final founded = draft.foundedOn;
    if (founded == null) {
      errors['foundedOn'] = 'Informe a data de fundação';
    } else if (founded.isAfter(today)) {
      errors['foundedOn'] = 'A data não pode ser futura';
    }
    text('title', draft.title, ChurchHistoryDraft.maxTitle, 'Informe o título');
    text('opening', draft.opening, ChurchHistoryDraft.maxOpening, 'Informe o texto de abertura');
    if (draft.motto.trim().length > ChurchHistoryDraft.maxMotto) errors['motto'] = 'Até ${ChurchHistoryDraft.maxMotto} caracteres';
    for (final (index, paragraph) in draft.paragraphs.indexed) {
      text('paragraphs[$index]', paragraph, ChurchHistoryDraft.maxParagraph, 'Escreva o parágrafo ou remova');
    }
    for (final (index, pillar) in draft.pillars.indexed) {
      text('pillars[$index].tag', pillar.tag, ChurchHistoryDraft.maxPillarTag, 'Informe a etiqueta');
      text('pillars[$index].title', pillar.title, ChurchHistoryDraft.maxPillarTitle, 'Informe o título');
      text('pillars[$index].text', pillar.text, ChurchHistoryDraft.maxPillarText, 'Informe o texto');
    }
    return errors;
  }

  @override
  void dispose() {
    load.dispose();
    save.dispose();
    super.dispose();
  }
}
