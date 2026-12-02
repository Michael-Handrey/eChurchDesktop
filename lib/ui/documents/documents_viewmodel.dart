import 'dart:async';

import 'package:echurch_desktop/core/command.dart';
import 'package:echurch_desktop/core/logging/app_logger.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/repositories/member/member_repository.dart';
import 'package:echurch_desktop/data/repositories/report/report_repository.dart';
import 'package:echurch_desktop/data/services/local/document_files.dart';
import 'package:echurch_desktop/domain/models/member/member.dart';
import 'package:echurch_desktop/domain/models/report/member_document.dart';
import 'package:flutter/foundation.dart';

/// Documentos de membro (Relatórios & Documentos > Documentos; Secretaria e Administrador): escolhe o documento na lista
/// (declaração de membro, carta de recomendação ou de transferência), busca o membro ativo e, nas cartas, informa a igreja
/// de destino. O PDF (texto padrão e assinatura da credencial) é gravado em Documentos\eChurch\Documentos e aberto.
class DocumentsViewModel({
  required final ReportRepository _reports,
  required final MemberRepository _members,
  required final DocumentFiles _documents,
  final DateTime Function() _now = DateTime.now,

  /// Espera entre a digitação e a busca (testes usam zero).
  final Duration searchDelay = const Duration(milliseconds: 300),
}) extends ChangeNotifier {
  final _log = AppLogger('DocumentsViewModel');

  /// Busca os membros ativos pelo nome (a partir de 2 letras).
  late final searchMembers = Command1<void, String>(_searchMembers);

  /// Gera o documento escolhido; devolve o caminho do PDF gravado.
  late final generate = Command0<String>(_generate);

  var _type = MemberDocumentType.declaration;
  var _search = '';
  var _results = const <MemberRow>[];
  MemberRow? _member;
  var _destinationChurch = '';
  var _destinationCity = '';
  Timer? _debounce;

  static const minSearch = 2;

  MemberDocumentType get type => _type;
  String get search => _search;
  List<MemberRow> get results => _results;
  MemberRow? get member => _member;
  String get destinationChurch => _destinationChurch;
  String get destinationCity => _destinationCity;

  /// Pode gerar: membro escolhido e, nas cartas, a igreja de destino.
  bool get canGenerate => _member != null && (!_type.needsDestination || _destinationChurch.trim().isNotEmpty) && !generate.running;

  void selectType(MemberDocumentType type) {
    if (type == _type || generate.running) return;
    _type = type;
    notifyListeners();
  }

  void setSearch(String value) {
    if (value == _search) return;
    _search = value;
    _debounce?.cancel();
    if (value.trim().length < minSearch) {
      _results = const [];
      notifyListeners();
      return;
    }
    notifyListeners();
    _debounce = Timer(searchDelay, () => searchMembers.execute(value.trim()));
  }

  void selectMember(MemberRow member) {
    _member = member;
    _results = const [];
    notifyListeners();
  }

  /// "Trocar": volta para a busca (mantém o texto).
  void clearMember() {
    _member = null;
    notifyListeners();
  }

  void setDestinationChurch(String value) {
    if (value == _destinationChurch) return;
    _destinationChurch = value;
    notifyListeners();
  }

  void setDestinationCity(String value) {
    if (value == _destinationCity) return;
    _destinationCity = value;
    notifyListeners();
  }

  Future<Result<void>> _searchMembers(String text) async {
    try {
      switch (await _members.search(status: MemberStatus.active, text: text, size: 8)) {
        case Ok(:final value):
          // Só vale se o texto não mudou enquanto buscava.
          if (text == _search.trim()) _results = value.items;
          return Result.done;
        case Error(:final error):
          _log.error('Falha ao buscar os membros', error: error, stackTrace: error.stackTrace);
          return Result.error(error);
      }
    } finally {
      notifyListeners();
    }
  }

  Future<Result<String>> _generate() async {
    final member = _member;
    if (member == null) return Result.ok('');
    final type = _type;
    switch (await _reports.memberDocument(
      member.id,
      type,
      destinationChurch: type.needsDestination ? _destinationChurch : null,
      destinationCity: type.needsDestination ? _destinationCity : null,
    )) {
      case Ok(:final value):
        final now = _now();
        String two(int n) => n.toString().padLeft(2, '0');
        final name = '${type.fileName}-${member.id}-${now.year}${two(now.month)}${two(now.day)}-${two(now.hour)}${two(now.minute)}${two(now.second)}.pdf';
        final saved = await _documents.saveAndOpen(folder: 'Documentos', name: name, bytes: value);
        if (saved case Error(:final error)) _log.error('Falha ao gravar o documento', error: error, stackTrace: error.stackTrace);
        return saved;
      case Error(:final error):
        _log.error('Falha ao gerar o documento ${type.apiValue}', error: error, stackTrace: error.stackTrace);
        return Result.error(error);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    searchMembers.dispose();
    generate.dispose();
    super.dispose();
  }
}
