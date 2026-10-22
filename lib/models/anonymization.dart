/// Categories of personal data removed from reports before any analysis.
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

  /// Used to build placeholders such as `[NOME_1]`.
  final String tag;

  /// Human-readable label shown in the UI.
  final String label;
}

/// One distinct piece of sensitive data that was replaced by a placeholder.
///
/// The original value is intentionally not stored anywhere.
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

  /// The input text with every sensitive value replaced by a placeholder.
  final String text;
  final List<AnonymizedEntity> entities;

  int get totalOccurrences =>
      entities.fold(0, (sum, entity) => sum + entity.occurrences);
}
