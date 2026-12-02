import 'dart:convert';
import 'dart:io';

import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:file_selector/file_selector.dart';

/// A pasta onde o app grava os PDFs (carteirinhas, relatórios, fichas, cartas, listas do Vaso de Oração), cada tipo numa
/// subpasta. Padrão: `<Documentos do Windows>\eChurch` (a pasta Documentos de verdade, mesmo quando o Windows a leva para
/// o OneDrive). O usuário pode escolher outra (Configurações > Geral); a escolha vale para este computador.
abstract interface class DocumentFolder {
  /// A pasta em uso: a escolhida ou a padrão.
  Future<String> current();

  /// A padrão: `<Documentos do Windows>\eChurch`.
  Future<String> standard();

  /// O usuário escolheu outra pasta.
  Future<bool> isCustom();

  /// Passa a usar [path] ([path] nulo = volta à padrão). Cria a pasta se não existir. Devolve a pasta em uso.
  Future<Result<String>> choose(String? path);

  /// Abre a pasta em uso (ou a [subfolder] dela) no Explorador de Arquivos; cria se ainda não existir.
  Future<Result<void>> open({String? subfolder});

  /// A janela do Windows para escolher uma pasta; nulo = cancelou.
  Future<String?> pick({String? initialDirectory});
}

/// Windows: a pasta Documentos pelo próprio Windows (`[Environment]::GetFolderPath('MyDocuments')`) e a escolha guardada
/// em `%APPDATA%\eChurch\preferencias.json` (`documentsFolder`).
class DocumentFolderWindows implements DocumentFolder {
  String? _standard;
  String? _custom;
  var _loaded = false;

  File get _preferences {
    final appData = Platform.environment['APPDATA'] ?? Directory.systemTemp.path;
    return File('$appData\\eChurch\\preferencias.json');
  }

  @override
  Future<String> standard() async => _standard ??= '${await _windowsDocuments()}\\eChurch';

  /// A pasta Documentos do Windows (pode estar no OneDrive); sem resposta, `%USERPROFILE%\Documents`.
  Future<String> _windowsDocuments() async {
    try {
      final result = await Process.run('powershell', ['-NoProfile', '-NonInteractive', '-Command', "[Environment]::GetFolderPath('MyDocuments')"]);
      final path = (result.stdout as String).trim();
      if (result.exitCode == 0 && path.isNotEmpty) return path;
    } on Exception {
      // Sem PowerShell: a pasta de sempre.
    }
    return '${Platform.environment['USERPROFILE'] ?? Directory.systemTemp.path}\\Documents';
  }

  Future<String?> _customFolder() async {
    if (_loaded) return _custom;
    _loaded = true;
    try {
      if (await _preferences.exists()) {
        final json = jsonDecode(await _preferences.readAsString());
        final value = json is Map ? json['documentsFolder'] : null;
        _custom = value is String && value.trim().isNotEmpty ? value.trim() : null;
      }
    } on Exception {
      _custom = null; // arquivo ilegível: usa a padrão
    }
    return _custom;
  }

  @override
  Future<String> current() async => await _customFolder() ?? await standard();

  @override
  Future<bool> isCustom() async => await _customFolder() != null;

  @override
  Future<Result<String>> choose(String? path) async {
    try {
      final folder = path == null || path.trim().isEmpty ? null : path.trim();
      if (folder != null) await Directory(folder).create(recursive: true);
      final file = _preferences;
      await file.parent.create(recursive: true);
      Map<String, dynamic> json = {};
      if (await file.exists()) {
        try {
          final current = jsonDecode(await file.readAsString());
          if (current is Map<String, dynamic>) json = current;
        } on FormatException {
          json = {};
        }
      }
      folder == null ? json.remove('documentsFolder') : json['documentsFolder'] = folder;
      await file.writeAsString(const JsonEncoder.withIndent('  ').convert(json), flush: true);
      _custom = folder;
      _loaded = true;
      return Result.ok(await current());
    } on Exception catch (e, st) {
      return Result.error(StorageException(cause: e, stackTrace: st));
    }
  }

  @override
  Future<Result<void>> open({String? subfolder}) async {
    try {
      final base = await current();
      final directory = Directory(subfolder == null ? base : '$base\\$subfolder');
      await directory.create(recursive: true);
      await Process.start('explorer', [directory.path], mode: ProcessStartMode.detached);
      return Result.done;
    } on Exception catch (e, st) {
      return Result.error(StorageException(cause: e, stackTrace: st));
    }
  }

  @override
  Future<String?> pick({String? initialDirectory}) => getDirectoryPath(initialDirectory: initialDirectory, confirmButtonText: 'Usar esta pasta');
}
