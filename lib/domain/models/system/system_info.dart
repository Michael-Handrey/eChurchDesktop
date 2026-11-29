import 'package:equatable/equatable.dart';

/// Regras de idade do sistema (Configurações > Geral; só o Administrador altera). Antes de carregar da API,
/// valem os valores de antes ([SystemRules.defaults]).
class const SystemRules({
  /// Até que idade aparece como "criança" (painel, aniversariantes).
  final int childMaxAge = 10,

  /// A partir de que idade a criança pode "Tornar membro".
  final int memberMinAge = 12,

  /// Maioridade: o cadastro de Crianças e Adolescentes vai até um ano antes; filtro "Menores de", líder/vice
  /// de ministério e nome da mãe obrigatório usam este número.
  final int adultAge = 18,
  final DateTime? updatedAt,
  final String? updatedBy,
}) extends Equatable {
  static const defaults = SystemRules();

  /// Idade máxima do cadastro de Crianças e Adolescentes (e das faixas de ministério).
  int get childrenMaxAge => adultAge - 1;

  @override
  List<Object?> get props => [childMaxAge, memberMinAge, adultAge, updatedAt, updatedBy];
}
