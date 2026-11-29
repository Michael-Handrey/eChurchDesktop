import 'package:equatable/equatable.dart';

/// Igreja (sede ou filial) para escolha em tela. [name] já vem pronto: "Sede - Rolândia", "Filial - Londrina".
/// [active] falso: desativada (sai do seletor e das escolhas de cadastro novo; aparece em quem já é dela).
class const ChurchSummary({required final int id, required final String name, final bool headquarters = false, final bool active = true}) extends Equatable {
  /// Nome na lista de escolha: a desativada aparece marcada.
  String get label => active ? name : '$name (desativada)';

  @override
  List<Object?> get props => [id, name, headquarters, active];
}
