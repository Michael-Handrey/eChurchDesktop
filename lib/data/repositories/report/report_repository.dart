import 'dart:typed_data';

import 'package:echurch_desktop/core/result.dart';
import 'package:echurch_desktop/domain/models/report/member_document.dart';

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

  /// Membros (uma igreja por página). [churchId] e [roleId] nulos = todos; [withoutRole] = só os sem cargo;
  /// [includeInactive] traz também os desativados; [onlyInactive] só os desativados; [byRole] ordena por cargo (e por nome
  /// dentro dele), senão por nome.
  /// Erro: `ValidationException` quando não há ninguém para listar.
  Future<Result<Uint8List>> members({int? churchId, int? roleId, bool withoutRole = false, bool includeInactive = false, bool onlyInactive = false, bool byRole = false});

  /// Ficha do membro (o cadastro completo, de qualquer situação).
  Future<Result<Uint8List>> memberRecord(int personId);

  /// Declaração de membro ou carta (só membro ativo). Nas cartas, [destinationChurch] é obrigatória.
  /// Erro: `ValidationException` com a mensagem da API.
  Future<Result<Uint8List>> memberDocument(int personId, MemberDocumentType type, {String? destinationChurch, String? destinationCity});

  /// Resumo da igreja (estatística dos membros). [churchId] nulo = todas, cada uma numa página, e o total geral.
  Future<Result<Uint8List>> churchSummary({int? churchId});
}
