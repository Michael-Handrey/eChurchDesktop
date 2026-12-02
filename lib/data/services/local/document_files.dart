import 'dart:io';
import 'dart:typed_data';

import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/data/services/local/document_folder.dart';

/// Documentos gerados pelo app (PDFs de carteirinhas e relatórios): grava e abre no programa padrão do Windows.
abstract interface class DocumentFiles {
  /// Grava em `<pasta dos documentos>\[folder]\[name]` e abre. Devolve o caminho gravado.
  Future<Result<String>> saveAndOpen({required String folder, required String name, required Uint8List bytes});
}

/// Windows: a pasta dos documentos ([DocumentFolder]: a padrão, `<Documentos>\eChurch`, ou a escolhida nas
/// Configurações) e o "abrir com o programa padrão" do Explorer.
class DocumentFilesWindows({required final DocumentFolder _folder}) implements DocumentFiles {
  @override
  Future<Result<String>> saveAndOpen({required String folder, required String name, required Uint8List bytes}) async {
    try {
      final directory = Directory('${await _folder.current()}\\$folder');
      await directory.create(recursive: true);
      final file = File('${directory.path}\\$name');
      await file.writeAsBytes(bytes, flush: true);
      // "start" abre o PDF no leitor padrão; não espera o leitor fechar.
      await Process.start('cmd', ['/c', 'start', '', file.path], runInShell: false, mode: ProcessStartMode.detached);
      return Result.ok(file.path);
    } on Exception catch (e, st) {
      return Result.error(StorageException(cause: e, stackTrace: st));
    }
  }
}
