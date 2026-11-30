import 'dart:typed_data';

import 'package:echurch_desktop/core/result.dart';

/// Relatórios em PDF (Secretaria/Administrador).
abstract interface class ReportRepository {
  /// Ministérios: os membros de cada um, com o cargo/função. [churchId] e [ministryId] nulos = todos.
  /// Erro: `ValidationException` quando não há ninguém para listar.
  Future<Result<Uint8List>> ministries({int? churchId, int? ministryId});
}
