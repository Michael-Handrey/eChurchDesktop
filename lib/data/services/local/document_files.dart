import 'dart:io';
import 'dart:typed_data';

import 'package:echurch_desktop/core/exceptions/app_exception.dart';
import 'package:echurch_desktop/core/result.dart';

/// Documentos gerados pelo app (PDFs de carteirinhas e relatórios): grava e abre no programa padrão do Windows.
abstract interface class DocumentFiles {
  /// Grava em `Documentos\eChurch\[folder]\[name]` e abre. Devolve o caminho gravado.
  Future<Result<String>> saveAndOpen({required String folder, required String name, required Uint8List bytes});
}

/// Windows: a pasta Documentos do usuário e o "abrir com o programa padrão" do Explorer.
class DocumentFilesWindows implements DocumentFiles {
  @override
  Future<Result<String>> saveAndOpen({required String folder, required String name, required Uint8List bytes}) async {
    try {
      final home = Platform.environment['USERPROFILE'] ?? Directory.systemTemp.path;
      final directory = Directory('$home\\Documents\\eChurch\\$folder');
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
