import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'models/audio_segment.dart';
import 'models/audio_translation_result.dart';

abstract final class AudioDocumentExporter {
  static String baseFileStem(String sourceFileName) {
    final dot = sourceFileName.lastIndexOf('.');
    final rawStem = dot > 0 ? sourceFileName.substring(0, dot) : sourceFileName;
    final safe = rawStem
        .trim()
        .replaceAll(RegExp(r'[^a-zA-Z0-9_-]+'), '_')
        .replaceAll(RegExp(r'_+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (safe.isEmpty) return 'audio_translation';
    return safe.length > 64 ? safe.substring(0, 64) : safe;
  }

  static Future<pw.Font> _loadFont(pw.Font? font) async {
    if (font != null) return font;
    final data = await rootBundle.load('assets/fonts/Inter.ttf');
    return pw.Font.ttf(data);
  }

  static String _formatUtc(DateTime dt) {
    final utc = dt.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${utc.year}-${two(utc.month)}-${two(utc.day)} '
        '${two(utc.hour)}:${two(utc.minute)} UTC';
  }

  static Future<Uint8List> buildTranslationPdf({
    required AudioTranslationResult result,
    required bool Function(AudioSegment) isMine,
    required String Function(AudioSegment) speakerLabel,
    String locale = 'vi',
    pw.Font? font,
  }) async {
    final isVi = locale != 'en';
    final bodyFont = await _loadFont(font);
    final doc = pw.Document(
      title: isVi ? 'Bản dịch tệp âm thanh' : 'Audio file translation',
      author: 'Vi - En Translate',
    );

    final meColor = PdfColor.fromInt(0xFF2563EB);
    final meBg = PdfColor.fromInt(0xFFEFF6FF);
    final otherColor = PdfColor.fromInt(0xFF64748B);
    final otherBg = PdfColor.fromInt(0xFFF8FAFC);
    final ink = PdfColor.fromInt(0xFF0F172A);
    final muted = PdfColor.fromInt(0xFF475569);
    final border = PdfColor.fromInt(0xFFCBD5E1);

    final mineCount = result.segments.where(isMine).length;
    final otherCount = result.segments.length - mineCount;

    final baseStyle = pw.TextStyle(font: bodyFont, fontSize: 10.5, color: ink);
    final smallStyle = pw.TextStyle(font: bodyFont, fontSize: 9, color: muted);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        theme: pw.ThemeData.withFont(base: bodyFont, bold: bodyFont),
        footer: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          margin: const pw.EdgeInsets.only(top: 12),
          child: pw.Text(
            'Vi - En Translate · ${context.pageNumber}/${context.pagesCount}',
            style: pw.TextStyle(font: bodyFont, fontSize: 8.5, color: muted),
          ),
        ),
        build: (context) => [
          pw.Text(
            isVi ? 'BẢN DỊCH TỆP ÂM THANH' : 'AUDIO FILE TRANSLATION',
            style: pw.TextStyle(
              font: bodyFont,
              fontSize: 18,
              fontWeight: pw.FontWeight.bold,
              color: ink,
            ),
          ),
          pw.SizedBox(height: 6),
          pw.Text(
            '${isVi ? 'Tệp nguồn' : 'Source file'}: ${result.sourceFileName}',
            style: smallStyle,
          ),
          pw.Text(
            '${isVi ? 'Thời điểm xuất' : 'Generated'}: ${_formatUtc(result.generatedAt)}',
            style: smallStyle,
          ),
          pw.SizedBox(height: 8),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: PdfColor.fromInt(0xFFF1F5F9),
              border: pw.Border.all(color: border, width: 0.6),
              borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Text(
              isVi
                  ? 'Tôi: $mineCount lượt  ·  Những người còn lại: $otherCount lượt'
                  : 'Me: $mineCount turn(s)  ·  Other participants: $otherCount turn(s)',
              style: pw.TextStyle(
                font: bodyFont,
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
                color: ink,
              ),
            ),
          ),
          pw.SizedBox(height: 16),
          if (result.segments.isEmpty)
            pw.Text(
              isVi
                  ? 'Không phát hiện lời nói trong tệp âm thanh.'
                  : 'No speech detected in the audio file.',
              style: baseStyle,
            ),
          for (final segment in result.segments) ...[
            _pdfSegmentBlock(
              segment: segment,
              mine: isMine(segment),
              speaker: speakerLabel(segment),
              isVi: isVi,
              font: bodyFont,
              accent: isMine(segment) ? meColor : otherColor,
              background: isMine(segment) ? meBg : otherBg,
              ink: ink,
              muted: muted,
            ),
            pw.SizedBox(height: 10),
          ],
        ],
      ),
    );

    return doc.save();
  }

  static pw.Widget _pdfSegmentBlock({
    required AudioSegment segment,
    required bool mine,
    required String speaker,
    required bool isVi,
    required pw.Font font,
    required PdfColor accent,
    required PdfColor background,
    required PdfColor ink,
    required PdfColor muted,
  }) {
    final badgeText = mine
        ? (isVi ? 'TÔI' : 'ME')
        : (isVi ? 'NGƯỜI KHÁC · $speaker' : 'OTHER · $speaker');
    final original = (segment.turn.asrText ?? '').trim();
    final translation = (segment.turn.translation ?? '').trim();

    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.fromLTRB(12, 9, 12, 9),
      decoration: pw.BoxDecoration(
        color: background,
        border: pw.Border(
          left: pw.BorderSide(color: accent, width: 3.5),
        ),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  badgeText,
                  style: pw.TextStyle(
                    font: font,
                    fontSize: 9.5,
                    fontWeight: pw.FontWeight.bold,
                    color: accent,
                  ),
                ),
              ),
              pw.Text(
                segment.range,
                style: pw.TextStyle(font: font, fontSize: 8.5, color: muted),
              ),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            '${isVi ? 'Nguyên bản' : 'Original'}: ${original.isEmpty ? '—' : original}',
            style: pw.TextStyle(font: font, fontSize: 9.5, color: muted),
          ),
          pw.SizedBox(height: 3),
          pw.Text(
            '${isVi ? 'Bản dịch' : 'Translation'}: ${translation.isEmpty ? '—' : translation}',
            style: pw.TextStyle(font: font, fontSize: 10.5, color: ink),
          ),
        ],
      ),
    );
  }

  static Uint8List buildTranslationDocx({
    required AudioTranslationResult result,
    required bool Function(AudioSegment) isMine,
    required String Function(AudioSegment) speakerLabel,
    String locale = 'vi',
  }) {
    final isVi = locale != 'en';
    final mineCount = result.segments.where(isMine).length;
    final otherCount = result.segments.length - mineCount;

    final body = StringBuffer()
      ..write(
        _docxParagraph(
          isVi ? 'BẢN DỊCH TỆP ÂM THANH' : 'AUDIO FILE TRANSLATION',
          bold: true,
          sizeHalfPts: 34,
          colorHex: '0F172A',
          spaceAfter: 120,
        ),
      )
      ..write(
        _docxParagraph(
          '${isVi ? 'Tệp nguồn' : 'Source file'}: ${result.sourceFileName}',
          sizeHalfPts: 20,
          colorHex: '475569',
          spaceAfter: 40,
        ),
      )
      ..write(
        _docxParagraph(
          '${isVi ? 'Thời điểm xuất' : 'Generated'}: ${_formatUtc(result.generatedAt)}',
          sizeHalfPts: 20,
          colorHex: '475569',
          spaceAfter: 100,
        ),
      )
      ..write(
        _docxParagraph(
          isVi
              ? 'Tôi: $mineCount lượt · Những người còn lại: $otherCount lượt'
              : 'Me: $mineCount turn(s) · Other participants: $otherCount turn(s)',
          bold: true,
          sizeHalfPts: 22,
          colorHex: '1E293B',
          shadingHex: 'F1F5F9',
          spaceAfter: 200,
        ),
      );

    if (result.segments.isEmpty) {
      body.write(
        _docxParagraph(
          isVi
              ? 'Không phát hiện lời nói trong tệp âm thanh.'
              : 'No speech detected in the audio file.',
          sizeHalfPts: 22,
          colorHex: '334155',
        ),
      );
    }

    for (final segment in result.segments) {
      final mine = isMine(segment);
      final speaker = speakerLabel(segment);
      final shading = mine ? 'EFF6FF' : 'F1F5F9';
      final accent = mine ? '2563EB' : '475569';
      final badge = mine
          ? (isVi ? '[TÔI]' : '[ME]')
          : (isVi ? '[NGƯỜI KHÁC — $speaker]' : '[OTHER — $speaker]');
      final original = (segment.turn.asrText ?? '').trim();
      final translation = (segment.turn.translation ?? '').trim();

      body
        ..write(
          _docxParagraph(
            '$badge  ${segment.range}',
            bold: true,
            sizeHalfPts: 21,
            colorHex: accent,
            shadingHex: shading,
            borderLeftHex: accent,
            spaceBefore: 120,
            spaceAfter: 40,
          ),
        )
        ..write(
          _docxParagraph(
            '${isVi ? 'Nguyên bản' : 'Original'}: ${original.isEmpty ? '—' : original}',
            sizeHalfPts: 20,
            colorHex: '475569',
            shadingHex: shading,
            borderLeftHex: accent,
            spaceAfter: 40,
          ),
        )
        ..write(
          _docxParagraph(
            '${isVi ? 'Bản dịch' : 'Translation'}: ${translation.isEmpty ? '—' : translation}',
            sizeHalfPts: 22,
            colorHex: '0F172A',
            shadingHex: shading,
            borderLeftHex: accent,
            spaceAfter: 120,
          ),
        );
    }

    return _buildDocxArchive(body.toString());
  }

  static Uint8List buildMinutesDocx({
    required AudioTranslationResult result,
    String locale = 'vi',
  }) {
    final isVi = locale != 'en';
    final body = StringBuffer()
      ..write(
        _docxParagraph(
          isVi ? 'BIÊN BẢN TÓM TẮT CUỘC HỌP' : 'MEETING SUMMARY & MINUTES',
          bold: true,
          sizeHalfPts: 34,
          colorHex: '0F172A',
          spaceAfter: 120,
        ),
      )
      ..write(
        _docxParagraph(
          '${isVi ? 'Tệp nguồn' : 'Source file'}: ${result.sourceFileName}',
          sizeHalfPts: 20,
          colorHex: '475569',
          spaceAfter: 40,
        ),
      )
      ..write(
        _docxParagraph(
          '${isVi ? 'Thời điểm lập' : 'Generated'}: ${_formatUtc(result.generatedAt)}',
          sizeHalfPts: 20,
          colorHex: '475569',
          spaceAfter: 200,
        ),
      )
      ..write(
        _docxParagraph(
          isVi ? 'TÓM TẮT CUỘC HỌP' : 'EXECUTIVE SUMMARY',
          bold: true,
          sizeHalfPts: 26,
          colorHex: '2563EB',
          spaceBefore: 120,
          spaceAfter: 80,
        ),
      );

    for (final line in result.summary.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      body.write(
        _docxParagraph(
          _stripInlineMarkdown(trimmed),
          sizeHalfPts: 22,
          colorHex: '0F172A',
          shadingHex: 'F8FAFC',
          spaceAfter: 80,
        ),
      );
    }

    body.write(
      _docxParagraph(
        isVi ? 'BIÊN BẢN CUỘC HỌP' : 'MEETING MINUTES',
        bold: true,
        sizeHalfPts: 26,
        colorHex: '2563EB',
        spaceBefore: 200,
        spaceAfter: 80,
      ),
    );

    for (final rawLine in result.minutesMd.split('\n')) {
      final line = rawLine.trim();
      if (line.isEmpty) continue;
      if (RegExp(r'^\|[\s:-]+\|$').hasMatch(line.replaceAll('|', '|'))) {
        final cells = line
            .split('|')
            .map((c) => c.trim())
            .where((c) => c.isNotEmpty)
            .toList();
        if (cells.isNotEmpty &&
            cells.every((c) => RegExp(r'^:?-{2,}:?$').hasMatch(c))) {
          continue;
        }
      }
      if (line.startsWith('### ')) {
        body.write(
          _docxParagraph(
            _stripInlineMarkdown(line.substring(4)),
            bold: true,
            sizeHalfPts: 22,
            colorHex: '1E293B',
            spaceBefore: 120,
            spaceAfter: 60,
          ),
        );
      } else if (line.startsWith('## ')) {
        body.write(
          _docxParagraph(
            _stripInlineMarkdown(line.substring(3)),
            bold: true,
            sizeHalfPts: 24,
            colorHex: '1E40AF',
            spaceBefore: 160,
            spaceAfter: 60,
          ),
        );
      } else if (line.startsWith('# ')) {
        body.write(
          _docxParagraph(
            _stripInlineMarkdown(line.substring(2)),
            bold: true,
            sizeHalfPts: 28,
            colorHex: '0F172A',
            spaceBefore: 180,
            spaceAfter: 80,
          ),
        );
      } else if (line.startsWith('- ') || line.startsWith('* ')) {
        body.write(
          _docxParagraph(
            '• ${_stripInlineMarkdown(line.substring(2))}',
            sizeHalfPts: 21,
            colorHex: '0F172A',
            indentLeft: 320,
            spaceAfter: 50,
          ),
        );
      } else if (line.startsWith('|') && line.endsWith('|')) {
        final row = line
            .split('|')
            .map((c) => _stripInlineMarkdown(c.trim()))
            .where((c) => c.isNotEmpty)
            .join('  |  ');
        if (row.isNotEmpty) {
          body.write(
            _docxParagraph(
              row,
              sizeHalfPts: 20,
              colorHex: '334155',
              shadingHex: 'F1F5F9',
              spaceAfter: 40,
            ),
          );
        }
      } else {
        body.write(
          _docxParagraph(
            _stripInlineMarkdown(line),
            sizeHalfPts: 21,
            colorHex: '0F172A',
            spaceAfter: 60,
          ),
        );
      }
    }

    return _buildDocxArchive(body.toString());
  }

  static String _stripInlineMarkdown(String text) => text
      .replaceAll('**', '')
      .replaceAll('`', '')
      .trim();

  static String _xmlEscape(String input) {
    final cleaned = StringBuffer();
    for (final rune in input.runes) {
      final valid =
          rune == 0x09 ||
          rune == 0x0A ||
          rune == 0x0D ||
          (rune >= 0x20 && rune <= 0xD7FF) ||
          (rune >= 0xE000 && rune <= 0xFFFD) ||
          (rune >= 0x10000 && rune <= 0x10FFFF);
      if (!valid) continue;
      switch (rune) {
        case 0x26:
          cleaned.write('&amp;');
        case 0x3C:
          cleaned.write('&lt;');
        case 0x3E:
          cleaned.write('&gt;');
        case 0x22:
          cleaned.write('&quot;');
        case 0x27:
          cleaned.write('&apos;');
        default:
          cleaned.writeCharCode(rune);
      }
    }
    return cleaned.toString();
  }

  static String _docxParagraph(
    String text, {
    bool bold = false,
    int sizeHalfPts = 22,
    String colorHex = '0F172A',
    String? shadingHex,
    String? borderLeftHex,
    int spaceBefore = 0,
    int spaceAfter = 80,
    int indentLeft = 0,
  }) {
    final pPr = StringBuffer('<w:pPr>')
      ..write('<w:spacing w:before="$spaceBefore" w:after="$spaceAfter"/>');
    if (indentLeft > 0) {
      pPr.write('<w:ind w:left="$indentLeft"/>');
    }
    if (borderLeftHex != null) {
      pPr.write(
        '<w:pBdr><w:left w:val="single" w:sz="18" w:space="8" w:color="$borderLeftHex"/></w:pBdr>',
      );
    }
    if (shadingHex != null) {
      pPr.write('<w:shd w:val="clear" w:color="auto" w:fill="$shadingHex"/>');
    }
    pPr.write('</w:pPr>');

    final rPr = StringBuffer('<w:rPr>')
      ..write('<w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/>')
      ..write('<w:color w:val="$colorHex"/>')
      ..write('<w:sz w:val="$sizeHalfPts"/>')
      ..write('<w:szCs w:val="$sizeHalfPts"/>');
    if (bold) rPr.write('<w:b/>');
    rPr.write('</w:rPr>');

    return '<w:p>$pPr<w:r>$rPr<w:t xml:space="preserve">${_xmlEscape(text)}</w:t></w:r></w:p>';
  }

  static Uint8List _buildDocxArchive(String documentBodyXml) {
    const contentTypes =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>'
        '</Types>';

    const rootRels =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
        '</Relationships>';

    const docRels =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>'
        '</Relationships>';

    const stylesXml =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
        '<w:docDefaults><w:rPrDefault><w:rPr>'
        '<w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/>'
        '<w:sz w:val="22"/><w:szCs w:val="22"/>'
        '</w:rPr></w:rPrDefault></w:docDefaults>'
        '</w:styles>';

    final documentXml =
        '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
        '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
        '<w:body>'
        '$documentBodyXml'
        '<w:sectPr>'
        '<w:pgSz w:w="11906" w:h="16838"/>'
        '<w:pgMar w:top="1080" w:right="1080" w:bottom="1080" w:left="1080"/>'
        '</w:sectPr>'
        '</w:body>'
        '</w:document>';

    return _buildZipStore({
      '[Content_Types].xml': utf8.encode(contentTypes),
      '_rels/.rels': utf8.encode(rootRels),
      'word/_rels/document.xml.rels': utf8.encode(docRels),
      'word/styles.xml': utf8.encode(stylesXml),
      'word/document.xml': utf8.encode(documentXml),
    });
  }

  static Uint8List _buildZipStore(Map<String, List<int>> files) {
    final builder = BytesBuilder(copy: false);
    final central = BytesBuilder(copy: false);
    var offset = 0;

    for (final entry in files.entries) {
      final nameBytes = utf8.encode(entry.key);
      final data = entry.value is Uint8List
          ? entry.value as Uint8List
          : Uint8List.fromList(entry.value);
      final crc = _crc32(data);
      final size = data.length;

      final local = ByteData(30);
      local.setUint32(0, 0x04034B50, Endian.little);
      local.setUint16(4, 20, Endian.little); // version needed
      local.setUint16(6, 0x0800, Endian.little); // UTF-8 flag
      local.setUint16(8, 0, Endian.little); // STORE (method 0)
      local.setUint16(10, 0, Endian.little); // mod time
      local.setUint16(12, 0x5421, Endian.little); // mod date
      local.setUint32(14, crc, Endian.little);
      local.setUint32(18, size, Endian.little);
      local.setUint32(22, size, Endian.little);
      local.setUint16(26, nameBytes.length, Endian.little);
      local.setUint16(28, 0, Endian.little);

      builder
        ..add(local.buffer.asUint8List())
        ..add(nameBytes)
        ..add(data);

      final cd = ByteData(46);
      cd.setUint32(0, 0x02014B50, Endian.little);
      cd.setUint16(4, 20, Endian.little); // version made by
      cd.setUint16(6, 20, Endian.little); // version needed
      cd.setUint16(8, 0x0800, Endian.little); // UTF-8 flag
      cd.setUint16(10, 0, Endian.little); // STORE
      cd.setUint16(12, 0, Endian.little); // mod time
      cd.setUint16(14, 0x5421, Endian.little); // mod date
      cd.setUint32(16, crc, Endian.little);
      cd.setUint32(20, size, Endian.little);
      cd.setUint32(24, size, Endian.little);
      cd.setUint16(28, nameBytes.length, Endian.little);
      cd.setUint16(30, 0, Endian.little); // extra
      cd.setUint16(32, 0, Endian.little); // comment
      cd.setUint16(34, 0, Endian.little); // disk
      cd.setUint16(36, 0, Endian.little); // internal attr
      cd.setUint32(38, 0, Endian.little); // external attr
      cd.setUint32(42, offset, Endian.little);

      central
        ..add(cd.buffer.asUint8List())
        ..add(nameBytes);

      offset += 30 + nameBytes.length + size;
    }

    final centralBytes = central.toBytes();
    final eocd = ByteData(22);
    eocd.setUint32(0, 0x06054B50, Endian.little);
    eocd.setUint16(4, 0, Endian.little);
    eocd.setUint16(6, 0, Endian.little);
    eocd.setUint16(8, files.length, Endian.little);
    eocd.setUint16(10, files.length, Endian.little);
    eocd.setUint32(12, centralBytes.length, Endian.little);
    eocd.setUint32(16, offset, Endian.little);
    eocd.setUint16(20, 0, Endian.little);

    builder
      ..add(centralBytes)
      ..add(eocd.buffer.asUint8List());

    return builder.toBytes();
  }

  static final List<int> _crcTable = List<int>.generate(256, (i) {
    var c = i;
    for (var j = 0; j < 8; j++) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
    }
    return c;
  }, growable: false);

  static int _crc32(Uint8List data) {
    var crc = 0xFFFFFFFF;
    for (final byte in data) {
      crc = _crcTable[(crc ^ byte) & 0xFF] ^ (crc >>> 8);
    }
    return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }
}
