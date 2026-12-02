/// Documento de um membro (Relatórios & Documentos > Documentos), com o texto padrão e a assinatura da credencial.
/// [needsDestination]: as cartas pedem a igreja que recebe.
enum MemberDocumentType {
  declaration('DECLARATION', 'Declaração de membro', 'Declara que a pessoa é membro ativo da igreja, com documentos, cargo e batismo.', false),
  recommendation('RECOMMENDATION', 'Carta de recomendação', 'Recomenda o membro a outra igreja (visita ou viagem); válida por 90 dias.', true),
  transfer('TRANSFER', 'Carta de transferência', 'Transfere o membro para outra igreja (não desativa o cadastro sozinha).', true);

  const MemberDocumentType(this.apiValue, this.title, this.description, this.needsDestination);

  final String apiValue;
  final String title;
  final String description;
  final bool needsDestination;

  /// Nome do arquivo, sem a data ("declaracao-de-membro").
  String get fileName => switch (this) {
    declaration => 'declaracao-de-membro',
    recommendation => 'carta-de-recomendacao',
    transfer => 'carta-de-transferencia',
  };
}
