import 'package:equatable/equatable.dart';

/// Membro ativo na lista de carteirinhas. [problems]: o que impede a impressão ("Sem CPF", "Sem RG", "Sem data de
/// nascimento", "Menor de 12 anos"); vazio = pode imprimir. [printed]: já impressa (escolher de novo reimprime).
class const CredentialRow({
  required final int id,
  required final String name,
  final int? churchId,
  final String churchName = '',
  final String roleName = 'MEMBRO',
  final bool printed = false,
  final List<String> problems = const [],
}) extends Equatable {
  bool get canPrint => problems.isEmpty;

  @override
  List<Object?> get props => [id, name, churchId, churchName, roleName, printed, problems];
}
