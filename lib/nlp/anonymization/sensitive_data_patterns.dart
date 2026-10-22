import '../../models/anonymization.dart';
import '../common/text_patterns.dart';
import 'entity_match.dart';

/// A regular expression that finds one kind of sensitive data.
///
/// When the pattern needs context to be reliable (e.g. the label "RG:"),
/// the sensitive part is captured in a group named `value`, which must be
/// the last thing the pattern matches. Otherwise the whole match is
/// considered sensitive.
class SensitiveDataPattern {
  SensitiveDataPattern(this.type, String pattern)
    : regex = RegExp(pattern, unicode: true);

  final SensitiveDataType type;
  final RegExp regex;

  Iterable<EntityMatch> findAll(String text) {
    return regex.allMatches(text).map((match) {
      final value = match.groupNames.contains('value')
          ? match.namedGroup('value')!
          : match[0]!;
      return EntityMatch(
        start: match.end - value.length,
        end: match.end,
        type: type,
      );
    });
  }
}

/// Optional "nº", "n.", "no" between a label and its number.
const _numberSign = r'(?:n[º°o.]*\s*)?';

/// Identifiers commonly found in Brazilian clinical records.
final sensitiveDataPatterns = [
  // 123.456.789-09
  SensitiveDataPattern(
    SensitiveDataType.cpf,
    r'(?<!\d)\d{3}\.\d{3}\.\d{3}-\d{2}(?!\d)',
  ),
  // CPF: 12345678909
  SensitiveDataPattern(
    SensitiveDataType.cpf,
    r'CPF\s*:?\s*(?<value>\d{11})(?!\d)',
  ),
  // RG: 12.345.678-9
  SensitiveDataPattern(
    SensitiveDataType.rg,
    r'(?:RG|R\.G\.)\s*'
    '$_numberSign'
    r':?\s*(?<value>\d[\d.\-]*[\dXx])',
  ),
  // Cartão Nacional de Saúde: 15 digits, optionally grouped.
  SensitiveDataPattern(
    SensitiveDataType.healthCard,
    r'(?<!\d)\d{3}[ .]?\d{4}[ .]?\d{4}[ .]?\d{4}(?!\d)',
  ),
  // Prontuário nº 2023/0457
  SensitiveDataPattern(
    SensitiveDataType.recordNumber,
    '$wordStart(?:[Pp]rontuário|PRONTUÁRIO|[Rr]egistro|REGISTRO)\\s*'
    '$_numberSign'
    r':?\s*(?<value>\d[\d.\-/]*\d)',
  ),
  // CRP 06/123456
  SensitiveDataPattern(
    SensitiveDataType.professionalRegistry,
    r'CRP\s*'
    '$_numberSign'
    r':?\s*(?<value>\d{2}\s*/\s*\d{3,6})',
  ),
  // Data de nascimento: 14/05/1990
  SensitiveDataPattern(
    SensitiveDataType.birthDate,
    '$wordStart(?:[Dd]ata de [Nn]ascimento|DATA DE NASCIMENTO|'
    r'[Nn]ascid[oa] em|[Nn]asc\.|DN)'
    r'\s*:?\s*(?<value>\d{1,2}/\d{1,2}/\d{2,4})',
  ),
  SensitiveDataPattern(
    SensitiveDataType.email,
    r'[\w.+-]+@[\w-]+(?:\.[\w-]+)+',
  ),
  // (11) 98765-4321, 11 98765-4321, +55 11987654321
  SensitiveDataPattern(
    SensitiveDataType.phone,
    r'(?:\+55\s?)?(?:\(\d{2}\)|(?<!\d)\d{2})\s?9?\d{4}-?\d{4}(?!\d)',
  ),
  // Telefone: 3456-7890 (no area code, so it needs the label)
  SensitiveDataPattern(
    SensitiveDataType.phone,
    '$wordStart(?:[Tt]elefone|TELEFONE|[Cc]elular|CELULAR|[Tt]el\\.)'
    r'\s*:?\s*(?<value>\d{4,5}-?\d{4})(?!\d)',
  ),
  // 01234-567
  SensitiveDataPattern(SensitiveDataType.zipCode, r'(?<!\d)\d{5}-\d{3}(?!\d)'),
  // CEP: 01234567
  SensitiveDataPattern(
    SensitiveDataType.zipCode,
    r'CEP\s*:?\s*(?<value>\d{8})(?!\d)',
  ),
  // Rua das Flores, 120
  SensitiveDataPattern(
    SensitiveDataType.address,
    '$wordStart(?:[Rr]ua|R\\.|[Aa]venida|Av\\.|[Tt]ravessa|[Aa]lameda|'
    '[Ee]strada|[Rr]odovia|[Pp]raça)[ \\t]+'
    '(?:$nameParticle[ \\t]+)?$properNounSequence'
    r'(?:,?[ \t]*'
    '$_numberSign'
    r'\d+)?',
  ),
];
