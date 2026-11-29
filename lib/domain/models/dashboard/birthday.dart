import 'package:equatable/equatable.dart';

/// Aniversariante (membro ou criança) para o painel inicial.
class const Birthday({
  required final String name,
  required final DateTime date,

  /// Idade que completa nesse aniversário (nula para quem só consulta: do nascimento, só dia e mês).
  final int? age,

  /// Até 10 anos.
  final bool isChild = false,

  /// Do cadastro de Crianças e Adolescentes (de 0 a 17 anos).
  final bool fromChildren = false,
}) extends Equatable {
  /// "criança" (até 10 anos), "adolescente" (do cadastro de Crianças e Adolescentes, 11 a 17) ou nada.
  String? get tag => isChild ? 'criança' : (fromChildren ? 'adolescente' : null);

  @override
  List<Object?> get props => [name, date, age, isChild, fromChildren];
}
