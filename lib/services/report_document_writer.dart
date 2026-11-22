import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui';

import 'package:archive/archive.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';
import 'package:xml/xml.dart';

import '../models/report_document.dart';

enum ReportExportFormat {
  pdf('PDF', 'pdf', 'application/pdf'),
  docx(
    'Word',
    'docx',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  ),
  txt('Texto', 'txt', 'text/plain');

  const ReportExportFormat(this.label, this.extension, this.mimeType);

  final String label;
  final String extension;
  final String mimeType;
}

class ReportDocumentWriter {
  const ReportDocumentWriter();

  Future<Uint8List> write(
    ReportDocument document,
    ReportExportFormat format,
  ) async {
    return switch (format) {
      ReportExportFormat.pdf => _PdfWriter(document).write(),
      ReportExportFormat.docx => _DocxWriter(document).write(),
      ReportExportFormat.txt => Uint8List.fromList(
        utf8.encode(_plainText(document)),
      ),
    };
  }

  String fileName(String title, ReportExportFormat format) {
    final base = title
        .replaceAll(RegExp(r'[\\/:*?"<>|\n\r\t]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return '${base.isEmpty ? 'laudo' : base}.${format.extension}';
  }

  String _plainText(ReportDocument document) {
    final lines = <String>[document.title.toUpperCase(), ''];
    for (final section in document.sections) {
      if (section.title case final title?) lines.addAll([title.toUpperCase()]);
      for (final field in section.fields) {
        lines.add('${field.label}: ${field.value}');
      }
      for (final paragraph in section.paragraphs) {
        lines.addAll([paragraph, '']);
      }
      for (final item in section.items) {
        lines.add('- $item');
      }
      if (lines.last.isNotEmpty) lines.add('');
    }
    if (document.footer case final footer?) lines.add(footer);
    return lines.join('\n');
  }
}

class _PdfWriter {
  _PdfWriter(this.document);

  final ReportDocument document;

  static const _margin = 56.0;
  static const _bulletIndent = 14.0;
  static const _maxLabelWidthRatio = 0.4;
  static const _labelGap = 4.0;

  final _titleFont = PdfStandardFont(
    PdfFontFamily.helvetica,
    16,
    style: PdfFontStyle.bold,
  );
  final _headingFont = PdfStandardFont(
    PdfFontFamily.helvetica,
    12.5,
    style: PdfFontStyle.bold,
  );
  final _labelFont = PdfStandardFont(
    PdfFontFamily.helvetica,
    10.5,
    style: PdfFontStyle.bold,
  );
  final _bodyFont = PdfStandardFont(PdfFontFamily.helvetica, 10.5);
  final _footerFont = PdfStandardFont(
    PdfFontFamily.helvetica,
    8.5,
    style: PdfFontStyle.italic,
  );
  final _footerBrush = PdfSolidBrush(PdfColor(110, 110, 110));

  late final PdfDocument _pdf;
  late PdfPage _page;
  late double _width;
  var _y = 0.0;

  Future<Uint8List> write() async {
    _pdf = PdfDocument();
    _pdf.pageSettings.margins.all = _margin;
    _page = _pdf.pages.add();
    _width = _page.getClientSize().width;
    try {
      _drawText(
        document.title,
        _titleFont,
        after: 18,
        format: PdfStringFormat(alignment: PdfTextAlignment.center),
      );
      for (final section in document.sections) {
        _drawSection(section);
      }
      if (document.footer case final footer?) {
        _drawText(footer, _footerFont, before: 12, brush: _footerBrush);
      }
      return Uint8List.fromList(await _pdf.save());
    } finally {
      _pdf.dispose();
    }
  }

  void _drawSection(ReportDocumentSection section) {
    if (section.title case final title?) {
      _keepLinesTogether(_headingFont.height + _bodyFont.height * 2);
      _drawText(title, _headingFont, before: 10, after: 6);
    }
    for (final field in section.fields) {
      _drawField(field);
    }
    for (final paragraph in section.paragraphs) {
      _drawText(paragraph, _bodyFont, after: 8);
    }
    for (final item in section.items) {
      _keepLinesTogether(_bodyFont.height);
      _page.graphics.drawEllipse(
        Rect.fromLTWH(3, _y + _bodyFont.height / 2 - 2, 3.5, 3.5),
        brush: PdfSolidBrush(PdfColor(60, 60, 60)),
      );
      _drawText(item, _bodyFont, indent: _bulletIndent, after: 4);
    }
    _y += 6;
  }

  void _drawField(ReportDocumentField field) {
    final label = '${_safe(field.label)}:';
    final labelWidth = _labelFont.measureString(label).width + _labelGap;
    _keepLinesTogether(_bodyFont.height);
    if (labelWidth > _width * _maxLabelWidthRatio) {
      _drawText(label, _labelFont, after: 2);
      _drawText(field.value, _bodyFont, after: 6);
      return;
    }
    _page.graphics.drawString(
      label,
      _labelFont,
      bounds: Rect.fromLTWH(0, _y, labelWidth + 1, _labelFont.height),
    );
    if (field.value.trim().isEmpty) {
      _y += _bodyFont.height + 6;
      return;
    }
    _drawText(field.value, _bodyFont, indent: labelWidth, after: 6);
  }

  void _drawText(
    String text,
    PdfFont font, {
    double before = 0,
    double after = 0,
    double indent = 0,
    PdfBrush? brush,
    PdfStringFormat? format,
  }) {
    final result =
        PdfTextElement(
          text: _safe(text),
          font: font,
          brush: brush,
          format: format,
        ).draw(
          page: _page,
          bounds: Rect.fromLTWH(indent, _y + before, _width - indent, 0),
          format: PdfLayoutFormat(layoutType: PdfLayoutType.paginate),
        );
    if (result == null) return;
    _page = result.page;
    _y = result.bounds.bottom + after;
  }

  void _keepLinesTogether(double height) {
    if (_y + height <= _page.getClientSize().height) return;
    _page = _pdf.pages.add();
    _y = 0;
  }

  static const _replacements = {
    '–': '-', '—': '-', '−': '-', '…': '...', '•': '-', '‘': "'", '’': "'", //
    '“': '"', '”': '"', '≥': '>=', '≤': '<=', '→': '->', '←': '<-', //
    '\u00a0': ' ', '\t': '    ',
  };

  /// The built-in PDF fonts are drawn here with single-byte (Latin-1)
  /// encoding: anything above U+00FF, even "–" and "•", comes out blank.
  String _safe(String text) {
    final safe = StringBuffer();
    for (final rune in text.runes) {
      final char = String.fromCharCode(rune);
      if (_replacements[char] case final replacement?) {
        safe.write(replacement);
      } else if (rune < 256) {
        safe.write(char);
      } else {
        safe.write('?');
      }
    }
    return safe.toString();
  }
}

class _DocxWriter {
  _DocxWriter(this.document);

  final ReportDocument document;

  static const _wordNamespace =
      'http://schemas.openxmlformats.org/wordprocessingml/2006/main';

  Uint8List write() {
    final archive = Archive()
      ..addFile(ArchiveFile.string('[Content_Types].xml', _contentTypes))
      ..addFile(ArchiveFile.string('_rels/.rels', _packageRelationships))
      ..addFile(
        ArchiveFile.string(
          'word/_rels/document.xml.rels',
          _documentRelationships,
        ),
      )
      ..addFile(ArchiveFile.string('word/styles.xml', _styles))
      ..addFile(ArchiveFile.string('word/document.xml', _documentXml()));
    return ZipEncoder().encodeBytes(archive);
  }

  String _documentXml() {
    final builder = XmlBuilder();
    builder.declaration(attributes: {'standalone': 'yes'});
    builder.element(
      'w:document',
      namespaceUris: {'w': _wordNamespace},
      nest: () {
        builder.element(
          'w:body',
          nest: () {
            _paragraph(
              builder,
              [_Run(document.title, bold: true, halfPoints: 32)],
              center: true,
              spacingAfter: 240,
            );
            for (final section in document.sections) {
              _section(builder, section);
            }
            if (document.footer case final footer?) {
              _paragraph(builder, [
                _Run(footer, italic: true, halfPoints: 17, color: '6E6E6E'),
              ], spacingBefore: 240);
            }
            builder.element(
              'w:sectPr',
              nest: () {
                builder.element(
                  'w:pgSz',
                  attributes: {'w:w': '11906', 'w:h': '16838'},
                );
                builder.element(
                  'w:pgMar',
                  attributes: {
                    'w:top': '1134',
                    'w:right': '1134',
                    'w:bottom': '1134',
                    'w:left': '1134',
                    'w:header': '709',
                    'w:footer': '709',
                    'w:gutter': '0',
                  },
                );
              },
            );
          },
        );
      },
    );
    return builder.buildDocument().toXmlString();
  }

  void _section(XmlBuilder builder, ReportDocumentSection section) {
    if (section.title case final title?) {
      _paragraph(
        builder,
        [_Run(title, bold: true, halfPoints: 26)],
        spacingBefore: 240,
        keepWithNext: true,
      );
    }
    for (final field in section.fields) {
      _paragraph(builder, [
        _Run('${field.label}: ', bold: true),
        _Run(field.value),
      ]);
    }
    for (final paragraph in section.paragraphs) {
      _paragraph(builder, [_Run(paragraph)], justify: true);
    }
    for (final item in section.items) {
      _paragraph(builder, [_Run('•\t$item')], hangingIndent: true);
    }
  }

  void _paragraph(
    XmlBuilder builder,
    List<_Run> runs, {
    bool center = false,
    bool justify = false,
    bool keepWithNext = false,
    bool hangingIndent = false,
    int spacingBefore = 0,
    int spacingAfter = 120,
  }) {
    builder.element(
      'w:p',
      nest: () {
        builder.element(
          'w:pPr',
          nest: () {
            if (keepWithNext) builder.element('w:keepNext');
            if (hangingIndent) {
              builder.element(
                'w:tabs',
                nest: () => builder.element(
                  'w:tab',
                  attributes: {'w:val': 'left', 'w:pos': '360'},
                ),
              );
            }
            builder.element(
              'w:spacing',
              attributes: {
                'w:before': '$spacingBefore',
                'w:after': '$spacingAfter',
              },
            );
            if (hangingIndent) {
              builder.element(
                'w:ind',
                attributes: {'w:left': '360', 'w:hanging': '360'},
              );
            }
            if (center || justify) {
              builder.element(
                'w:jc',
                attributes: {'w:val': center ? 'center' : 'both'},
              );
            }
          },
        );
        for (final run in runs) {
          _run(builder, run);
        }
      },
    );
  }

  void _run(XmlBuilder builder, _Run run) {
    builder.element(
      'w:r',
      nest: () {
        builder.element(
          'w:rPr',
          nest: () {
            if (run.bold) builder.element('w:b');
            if (run.italic) builder.element('w:i');
            if (run.color case final color?) {
              builder.element('w:color', attributes: {'w:val': color});
            }
            if (run.halfPoints case final size?) {
              builder.element('w:sz', attributes: {'w:val': '$size'});
            }
          },
        );
        final lines = run.text.split('\n');
        for (var index = 0; index < lines.length; index++) {
          if (index > 0) builder.element('w:br');
          final parts = lines[index].split('\t');
          for (var part = 0; part < parts.length; part++) {
            if (part > 0) builder.element('w:tab');
            builder.element(
              'w:t',
              attributes: {'xml:space': 'preserve'},
              nest: parts[part],
            );
          }
        }
      },
    );
  }

  static const _contentTypes = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
  <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
  <Default Extension="xml" ContentType="application/xml"/>
  <Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
  <Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
</Types>''';

  static const _packageRelationships = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>''';

  static const _documentRelationships = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
</Relationships>''';

  static const _styles = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:docDefaults>
    <w:rPrDefault>
      <w:rPr>
        <w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:eastAsia="Calibri" w:cs="Calibri"/>
        <w:sz w:val="22"/>
        <w:lang w:val="pt-BR"/>
      </w:rPr>
    </w:rPrDefault>
    <w:pPrDefault>
      <w:pPr>
        <w:spacing w:after="120" w:line="276" w:lineRule="auto"/>
      </w:pPr>
    </w:pPrDefault>
  </w:docDefaults>
</w:styles>''';
}

class _Run {
  const _Run(
    this.text, {
    this.bold = false,
    this.italic = false,
    this.halfPoints,
    this.color,
  });

  final String text;
  final bool bold;
  final bool italic;
  final int? halfPoints;
  final String? color;
}
