import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';

/// Extracts the plain text of an imported document (.pdf, .docx, .txt, .md).
class DocumentTextReader {
  const DocumentTextReader();

  static const supportedExtensions = ['pdf', 'docx', 'txt', 'md'];

  /// Throws a [FormatException] when the file type is not supported or the
  /// file cannot be read.
  String read({required String fileName, required Uint8List bytes}) {
    final extension = fileName.contains('.')
        ? fileName.split('.').last.toLowerCase()
        : '';
    return switch (extension) {
      'txt' || 'md' => _decodeText(bytes),
      'docx' => _readDocx(bytes),
      'pdf' => _readPdf(bytes),
      _ => throw FormatException(
        'formato não suportado (use ${supportedExtensions.join(', ')})',
      ),
    };
  }

  /// Most files are UTF-8; older Windows files are usually Latin-1.
  String _decodeText(Uint8List bytes) {
    try {
      return utf8.decode(bytes).replaceFirst('﻿', '');
    } on FormatException {
      return latin1.decode(bytes);
    }
  }

  String _readPdf(Uint8List bytes) {
    final PdfDocument document;
    try {
      document = PdfDocument(inputBytes: bytes);
    } catch (_) {
      throw const FormatException(
        'o PDF está corrompido ou protegido por senha',
      );
    }
    try {
      // Layout mode keeps each line of the page on its own line, which
      // preserves the "Rótulo: valor" structure the templates rely on.
      final text = PdfTextExtractor(document).extractText(layoutText: true);
      if (text.trim().isEmpty) {
        throw const FormatException(
          'o PDF não contém texto (pode ser uma imagem digitalizada)',
        );
      }
      return text.trim();
    } finally {
      document.dispose();
    }
  }

  String _readDocx(Uint8List bytes) {
    final Archive archive;
    try {
      archive = ZipDecoder().decodeBytes(bytes);
    } catch (_) {
      throw const FormatException('o arquivo .docx está corrompido');
    }
    final body = archive.findFile('word/document.xml');
    if (body == null) {
      throw const FormatException('o arquivo não é um documento do Word');
    }

    final document = XmlDocument.parse(utf8.decode(body.content));
    final paragraphs = document.descendants
        .whereType<XmlElement>()
        .where((element) => element.name.qualified == 'w:p')
        .map(_paragraphText);
    return paragraphs.join('\n').trim();
  }

  String _paragraphText(XmlElement paragraph) {
    final text = StringBuffer();
    for (final node in paragraph.descendants.whereType<XmlElement>()) {
      switch (node.name.qualified) {
        case 'w:t':
          text.write(node.innerText);
        case 'w:tab':
          text.write('\t');
        case 'w:br' || 'w:cr':
          text.write('\n');
      }
    }
    return text.toString();
  }
}
