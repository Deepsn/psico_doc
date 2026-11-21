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

  factory AnonymizedEntity.fromJson(Map<String, dynamic> json) {
    return AnonymizedEntity(
      type: SensitiveDataType.values.byName(json['type'] as String),
      placeholder: json['placeholder'] as String,
      occurrences: json['occurrences'] as int,
    );
  }

  final SensitiveDataType type;
  final String placeholder;
  final int occurrences;

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'placeholder': placeholder,
    'occurrences': occurrences,
  };
}

class AnonymizationResult {
  const AnonymizationResult({required this.text, required this.entities});

  factory AnonymizationResult.fromJson(Map<String, dynamic> json) {
    return AnonymizationResult(
      text: json['text'] as String,
      entities: [
        for (final item in json['entities'] as List)
          AnonymizedEntity.fromJson(item as Map<String, dynamic>),
      ],
    );
  }

  final String text;
  final List<AnonymizedEntity> entities;

  int get totalOccurrences =>
      entities.fold(0, (sum, entity) => sum + entity.occurrences);

  Map<String, dynamic> toJson() => {
    'text': text,
    'entities': [for (final entity in entities) entity.toJson()],
  };
}
