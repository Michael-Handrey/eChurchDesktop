import 'dart:typed_data';

import 'package:echurch_desktop/core/result.dart';

/// Relatórios em PDF (Secretaria/Administrador).
abstract interface class ReportRepository {
  /// Ministérios: os membros de cada um, com o cargo/função. [churchId] e [ministryId] nulos = todos.
  /// Erro: `ValidationException` quando não há ninguém para listar.
  Future<Result<Uint8List>> ministries({int? churchId, int? ministryId});

  /// Crianças e Adolescentes (do cadastro próprio e membros) de [minAge] a [maxAge] anos em [referenceDate] (nula = hoje),
  /// uma lista por igreja. Erro: `ValidationException` quando não há ninguém para listar ou a faixa é inválida.
  Future<Result<Uint8List>> children({int? churchId, required int minAge, required int maxAge, DateTime? referenceDate});

  /// Aniversariantes de [month] (1 a 12; membros e crianças), com a idade que completam em [year]. [churchId] nulo = todas.
  /// Erro: `ValidationException` quando ninguém faz aniversário no mês.
  Future<Result<Uint8List>> birthdays({int? churchId, required int month, required int year});
}
