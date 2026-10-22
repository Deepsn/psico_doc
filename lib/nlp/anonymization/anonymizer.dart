import '../../models/anonymization.dart';
import '../common/text_patterns.dart';
import 'entity_match.dart';
import 'name_recognizer.dart';
import 'sensitive_data_patterns.dart';

/// Stage 2 – removes personal data before anything is stored, displayed or
/// sent to a language model, as required for health data by the LGPD
/// (Lei nº 13.709/2018).
///
/// Regular expressions find structured identifiers (CPF, phone, e-mail...)
/// and rule-based NER finds person names. Each distinct value receives a
/// numbered placeholder so the text stays readable: "[NOME_1] relata...".
class Anonymizer {
  Anonymizer({
    NameRecognizer? nameRecognizer,
    List<SensitiveDataPattern>? patterns,
  }) : _nameRecognizer = nameRecognizer ?? NameRecognizer(),
       _patterns = patterns ?? sensitiveDataPatterns;

  final NameRecognizer _nameRecognizer;
  final List<SensitiveDataPattern> _patterns;

  AnonymizationResult anonymize(String text) {
    final detected = _removeOverlaps([
      for (final pattern in _patterns) ...pattern.findAll(text),
      ..._nameRecognizer.findNames(text),
    ]);
    final withNameParts = _removeOverlaps([
      ...detected,
      ..._findNameParts(text, detected),
    ]);
    return _replace(text, withNameParts);
  }

  /// Keeps the earliest (and, on ties, the longest) of overlapping matches.
  List<EntityMatch> _removeOverlaps(List<EntityMatch> matches) {
    final sorted = [...matches]
      ..sort((a, b) {
        if (a.start != b.start) return a.start.compareTo(b.start);
        if (a.length != b.length) return b.length.compareTo(a.length);
        return a.type.index.compareTo(b.type.index);
      });

    final kept = <EntityMatch>[];
    for (final match in sorted) {
      if (kept.isEmpty || !kept.last.overlaps(match)) kept.add(match);
    }
    return kept;
  }

  /// Finds parts of recognized names that appear alone elsewhere, e.g.
  /// "Mariana" after "Paciente: Mariana Alves Ferreira".
  List<EntityMatch> _findNameParts(String text, List<EntityMatch> detected) {
    final nameParts = detected
        .where((match) => match.type == SensitiveDataType.personName)
        .expand((match) => _nameWords(text.substring(match.start, match.end)))
        .expand(
          (word) => {word, capitalize(word.toLowerCase()), word.toUpperCase()},
        )
        .toSet();
    if (nameParts.isEmpty) return const [];

    final pattern = RegExp(
      '$wordStart(?:${nameParts.map(RegExp.escape).join('|')})$wordEnd',
      unicode: true,
    );
    return pattern
        .allMatches(text)
        .map(
          (match) => EntityMatch(
            start: match.start,
            end: match.end,
            type: SensitiveDataType.personName,
          ),
        )
        .toList();
  }

  AnonymizationResult _replace(String text, List<EntityMatch> matches) {
    final registry = _PlaceholderRegistry();
    final output = StringBuffer();
    var cursor = 0;

    for (final match in matches) {
      final value = text.substring(match.start, match.end);
      output
        ..write(text.substring(cursor, match.start))
        ..write(registry.placeholderFor(match.type, value));
      cursor = match.end;
    }
    output.write(text.substring(cursor));

    return AnonymizationResult(
      text: output.toString(),
      entities: registry.entities,
    );
  }
}

final _particle = RegExp('^$nameParticle\$');

/// Name words relevant for matching people, without particles ("da", "dos")
/// and very short words.
Set<String> _nameWords(String name) => name
    .split(RegExp(r'\s+'))
    .where((word) => word.length >= 3 && !_particle.hasMatch(word))
    .toSet();

/// Gives each distinct sensitive value a numbered placeholder and counts how
/// many times it was replaced.
///
/// Different mentions of the same person ("Mariana", "Mariana Alves
/// Ferreira") share one placeholder: two names are considered the same
/// person when the words of one are contained in the words of the other.
class _PlaceholderRegistry {
  final _placeholderByValue = <String, String>{};
  final _typeByPlaceholder = <String, SensitiveDataType>{};
  final _occurrences = <String, int>{};
  final _nameWordsByPlaceholder = <String, Set<String>>{};

  String placeholderFor(SensitiveDataType type, String value) {
    final key = '${type.name}:${_normalize(value)}';
    final placeholder =
        _placeholderByValue[key] ??
        (type == SensitiveDataType.personName ? _samePerson(value) : null) ??
        _newPlaceholder(type);

    _placeholderByValue[key] = placeholder;
    _occurrences.update(placeholder, (count) => count + 1, ifAbsent: () => 1);
    if (type == SensitiveDataType.personName) {
      _nameWordsByPlaceholder
          .putIfAbsent(placeholder, () => {})
          .addAll(_lowerCaseNameWords(value));
    }
    return placeholder;
  }

  List<AnonymizedEntity> get entities => [
    for (final MapEntry(key: placeholder, value: type)
        in _typeByPlaceholder.entries)
      AnonymizedEntity(
        type: type,
        placeholder: placeholder,
        occurrences: _occurrences[placeholder]!,
      ),
  ];

  String? _samePerson(String name) {
    final words = _lowerCaseNameWords(name);
    if (words.isEmpty) return null;

    for (final MapEntry(key: placeholder, value: knownWords)
        in _nameWordsByPlaceholder.entries) {
      if (knownWords.containsAll(words) || words.containsAll(knownWords)) {
        return placeholder;
      }
    }
    return null;
  }

  String _newPlaceholder(SensitiveDataType type) {
    final number = _typeByPlaceholder.values.where((t) => t == type).length + 1;
    final placeholder = '[${type.tag}_$number]';
    _typeByPlaceholder[placeholder] = type;
    return placeholder;
  }

  Set<String> _lowerCaseNameWords(String name) =>
      _nameWords(name).map((word) => word.toLowerCase()).toSet();

  /// "(11) 98765-4321" and "11987654321" are the same phone number.
  String _normalize(String value) => value.toLowerCase().replaceAll(
    RegExp(r'[^\p{L}\p{N}@]', unicode: true),
    '',
  );
}
