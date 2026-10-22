/// Stage 1 – normalizes and cleans raw text pasted by the professional.
///
/// Reports copied from PDFs or word processors often carry Windows line
/// breaks, invisible characters, broken hyphenation and repeated spaces.
class TextPreprocessor {
  const TextPreprocessor();

  static final _controlCharacters = RegExp(
    r'[\u0000-\u0008\u000B\u000C\u000E-\u001F​-‍﻿]',
  );
  static final _hyphenatedLineBreak = RegExp(
    r'(\p{L})-\n(\p{Ll})',
    unicode: true,
  );
  static final _repeatedSpaces = RegExp(r'[ \t]+');
  static final _repeatedBlankLines = RegExp(r'\n{3,}');

  String clean(String rawText) {
    final text = rawText
        .replaceAll('\r\n', '\n')
        .replaceAll('\r', '\n')
        .replaceAll(' ', ' ') // non-breaking space
        .replaceAll(RegExp('[“”]'), '"')
        .replaceAll(RegExp('[‘’]'), "'")
        .replaceAll(_controlCharacters, '')
        // "pa-\nciente" → "paciente"
        .replaceAllMapped(_hyphenatedLineBreak, (m) => '${m[1]}${m[2]}');

    final lines = text
        .split('\n')
        .map((line) => line.replaceAll(_repeatedSpaces, ' ').trim());

    return lines.join('\n').replaceAll(_repeatedBlankLines, '\n\n').trim();
  }
}
