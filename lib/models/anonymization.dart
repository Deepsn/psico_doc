enum SensitiveDataType {
  personName('NOME', 'Nome de pessoa'),
  cpf('CPF', 'CPF'),
  rg('RG', 'RG'),
  healthCard('CNS', 'Cartão Nacional de Saúde'),
  recordNumber('PRONTUARIO', 'Número de prontuário'),
  professionalRegistry('CRP', 'Registro profissional (CRP)'),
  birthDate('DATA_NASCIMENTO', 'Data de nascimento'),
  phone('TELEFONE', 'Telefone'),
  email('EMAIL', 'E-mail'),
  address('ENDERECO', 'Endereço'),
  zipCode('CEP', 'CEP');

  const SensitiveDataType(this.tag, this.label);

  final String tag;

  final String label;
}

class AnonymizedEntity {
  const AnonymizedEntity({
    required this.type,
    required this.placeholder,
    required this.occurrences,
  });

  final SensitiveDataType type;
  final String placeholder;
  final int occurrences;
}

class AnonymizationResult {
  const AnonymizationResult({required this.text, required this.entities});

  final String text;
  final List<AnonymizedEntity> entities;

  int get totalOccurrences =>
      entities.fold(0, (sum, entity) => sum + entity.occurrences);
}
