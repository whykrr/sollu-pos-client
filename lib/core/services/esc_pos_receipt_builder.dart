import 'dart:convert';
import 'dart:typed_data';

import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:image/image.dart' as img;
import 'package:sollu_pos_client/core/models/printer_model.dart';

/// Builder ESC/POS murni bergaya `mike42/escpos-php` (PHP Native):
/// - Menggunakan Font A (12x24) secara default (atau Font B 9x17 bila dipilih).
/// - Perataan kolom berbasis karakter monospace (space padding), tanpa `ESC $` / `FS .`.
/// - Word-wrap bersih di batas kata agar teks tidak terpotong di tengah kata.
/// - Mendukung logo raster `GS v 0` (standar escpos-php) dan fallback `ESC *`.
class EscPosReceiptBuilder {
  final PrinterPaperSize paperSize;
  final PrinterFontType defaultFont;
  final CapabilityProfile? profile;

  final List<int> _buffer = [];

  PosAlign _currentAlign = PosAlign.left;
  bool _currentBold = false;
  PrinterFontType _currentFont;
  int _currentWidthScale = 1;
  int _currentHeightScale = 1;

  EscPosReceiptBuilder({
    required this.paperSize,
    this.defaultFont = PrinterFontType.fontA,
    this.profile,
  }) : _currentFont = defaultFont {
    _init();
  }

  int get maxChars => paperSize.maxCharsFor(defaultFont);

  int maxCharsFor(PrinterFontType font) => paperSize.maxCharsFor(font);

  void _init() {
    // ESC @ (Initialize printer)
    _buffer.addAll([0x1B, 0x40]);
    // ESC M n (Select font A=0 / B=1)
    _buffer.addAll([0x1B, 0x4D, defaultFont == PrinterFontType.fontB ? 0x01 : 0x00]);
    // ESC 2 (Select default line spacing)
    _buffer.addAll([0x1B, 0x32]);
    // ESC t 0 (CP437 / PC437)
    _buffer.addAll([0x1B, 0x74, 0x00]);
    _currentAlign = PosAlign.left;
    _currentBold = false;
    _currentFont = defaultFont;
    _currentWidthScale = 1;
    _currentHeightScale = 1;
  }

  void _applyStyle({
    PosAlign? align,
    bool? bold,
    PrinterFontType? font,
    int? widthScale,
    int? heightScale,
  }) {
    final targetAlign = align ?? PosAlign.left;
    final targetBold = bold ?? false;
    final targetFont = font ?? defaultFont;
    final targetW = (widthScale ?? 1).clamp(1, 8);
    final targetH = (heightScale ?? 1).clamp(1, 8);

    if (targetFont != _currentFont) {
      _buffer.addAll([0x1B, 0x4D, targetFont == PrinterFontType.fontB ? 0x01 : 0x00]);
      _currentFont = targetFont;
    }

    if (targetAlign != _currentAlign) {
      final alignCode = switch (targetAlign) {
        PosAlign.left => 0x00,
        PosAlign.center => 0x01,
        PosAlign.right => 0x02,
      };
      _buffer.addAll([0x1B, 0x61, alignCode]);
      _currentAlign = targetAlign;
    }

    if (targetBold != _currentBold) {
      _buffer.addAll([0x1B, 0x45, targetBold ? 0x01 : 0x00]);
      _currentBold = targetBold;
    }

    if (targetW != _currentWidthScale || targetH != _currentHeightScale) {
      final sizeByte = ((targetW - 1) << 4) | (targetH - 1);
      _buffer.addAll([0x1D, 0x21, sizeByte]);
      _currentWidthScale = targetW;
      _currentHeightScale = targetH;
    }
  }

  /// Normalisasi karakter Unicode non-ASCII agar aman di-encode ke CP437 / Latin1
  static String sanitizeText(String input) {
    final normalized = input
        .replaceAll('\u2018', "'")
        .replaceAll('\u2019', "'")
        .replaceAll('\u00B4', "'")
        .replaceAll('\u201C', '"')
        .replaceAll('\u201D', '"')
        .replaceAll('\u00BB', '"')
        .replaceAll('\u00AB', '"')
        .replaceAll('\u2013', '-')
        .replaceAll('\u2014', '-')
        .replaceAll('\u00A0', ' ')
        .replaceAll('\u2022', '*')
        .replaceAll('\u221E', '~');

    final sb = StringBuffer();
    for (final codeUnit in normalized.runes) {
      if (codeUnit == 0x0A || codeUnit == 0x0D || (codeUnit >= 0x20 && codeUnit <= 0xFF)) {
        sb.writeCharCode(codeUnit);
      } else {
        sb.write('?');
      }
    }
    return sb.toString();
  }

  /// Word-wrap bersih di batas spasi sesuai lebar karakter per baris
  static List<String> wrapText(String text, int maxWidth) {
    if (maxWidth <= 0) return [text];
    final sanitized = sanitizeText(text);
    final rawLines = sanitized.split(RegExp(r'\r?\n'));
    final List<String> result = [];

    for (final rawLine in rawLines) {
      final line = rawLine.trimRight();
      if (line.isEmpty) {
        result.add('');
        continue;
      }
      if (line.length <= maxWidth) {
        result.add(line);
        continue;
      }

      // Pertahankan indentasi awal (misal '  + ' atau '  * ') untuk baris pertama
      final leadingSpacesMatch = RegExp(r'^ +').firstMatch(line);
      final continuationIndent = leadingSpacesMatch != null ? '  ' : '';

      var remaining = line;
      bool isFirst = true;
      while (remaining.isNotEmpty) {
        final currentIndent = isFirst ? '' : continuationIndent;
        final available = (maxWidth - currentIndent.length).clamp(1, maxWidth);

        if (remaining.length <= available) {
          result.add('$currentIndent$remaining');
          break;
        }

        // Cari spasi terakhir dalam rentang available
        int breakAt = remaining.lastIndexOf(' ', available);
        if (breakAt <= 0) {
          // Satu token panjang melebihi lebar kertas: potong di batas maxWidth
          result.add('$currentIndent${remaining.substring(0, available)}');
          remaining = remaining.substring(available).trimLeft();
        } else {
          result.add('$currentIndent${remaining.substring(0, breakAt).trimRight()}');
          remaining = remaining.substring(breakAt + 1).trimLeft();
        }
        isFirst = false;
      }
    }

    return result.isEmpty ? [''] : result;
  }

  /// Tulis baris teks dengan word-wrap bersih dan tanpa `ESC $`
  void text(
    String value, {
    PosAlign align = PosAlign.left,
    bool bold = false,
    PrinterFontType? font,
    int widthScale = 1,
    int heightScale = 1,
    int linesAfter = 0,
  }) {
    final targetFont = font ?? defaultFont;
    final effectiveCols = (maxCharsFor(targetFont) ~/ widthScale.clamp(1, 8)).clamp(1, 64);

    _applyStyle(
      align: align,
      bold: bold,
      font: targetFont,
      widthScale: widthScale,
      heightScale: heightScale,
    );

    final lines = wrapText(value, effectiveCols);
    for (final line in lines) {
      _buffer.addAll(latin1.encode(line));
      _buffer.add(0x0A); // LF
    }

    if (linesAfter > 0) {
      feed(linesAfter);
    }
  }

  /// Tulis baris 2 kolom rata kiri & kanan dengan padding spasi murni (gaya escpos-php)
  void columns(
    String left,
    String right, {
    bool bold = false,
    PrinterFontType? font,
  }) {
    final targetFont = font ?? defaultFont;
    final cols = maxCharsFor(targetFont);
    final cleanLeft = sanitizeText(left).trimRight();
    final cleanRight = sanitizeText(right).trim();

    if (cleanRight.isEmpty) {
      text(cleanLeft, bold: bold, font: targetFont);
      return;
    }
    if (cleanLeft.isEmpty) {
      text(cleanRight, align: PosAlign.right, bold: bold, font: targetFont);
      return;
    }

    _applyStyle(align: PosAlign.left, bold: bold, font: targetFont);

    if (cleanLeft.length + 1 + cleanRight.length <= cols) {
      final spaces = cols - cleanLeft.length - cleanRight.length;
      final line = '$cleanLeft${' ' * spaces}$cleanRight';
      _buffer.addAll(latin1.encode(line));
      _buffer.add(0x0A);
      return;
    }

    // Jika teks kiri terlalu panjang, wrap dulu lalu taruh kolom kanan pada baris terakhir
    final wrappedLeft = wrapText(cleanLeft, cols);
    for (int i = 0; i < wrappedLeft.length - 1; i++) {
      _buffer.addAll(latin1.encode(wrappedLeft[i]));
      _buffer.add(0x0A);
    }

    final lastLeft = wrappedLeft.last;
    if (lastLeft.length + 1 + cleanRight.length <= cols) {
      final spaces = cols - lastLeft.length - cleanRight.length;
      final line = '$lastLeft${' ' * spaces}$cleanRight';
      _buffer.addAll(latin1.encode(line));
      _buffer.add(0x0A);
    } else {
      _buffer.addAll(latin1.encode(lastLeft));
      _buffer.add(0x0A);
      _applyStyle(align: PosAlign.right, bold: bold, font: targetFont);
      _buffer.addAll(latin1.encode(cleanRight));
      _buffer.add(0x0A);
    }
  }

  /// Garis pemisah horizontal sepanjang lebar karakter font aktif
  void hr({String ch = '-', PrinterFontType? font}) {
    final targetFont = font ?? defaultFont;
    final char = ch.isNotEmpty ? ch[0] : '-';
    final cols = maxCharsFor(targetFont);
    _applyStyle(align: PosAlign.left, bold: false, font: targetFont);
    _buffer.addAll(latin1.encode(List.filled(cols, char).join()));
    _buffer.add(0x0A);
  }

  /// Cetak logo/gambar monochrome (`GS v 0` raster standar escpos-php, atau `ESC *` kompatibel)
  void image(
    img.Image grayscaleCanvas, {
    PrinterImageMode mode = PrinterImageMode.raster,
  }) {
    _applyStyle(align: PosAlign.center, bold: false);

    if (mode == PrinterImageMode.bitImageColumn && profile != null) {
      final escPaper = paperSize == PrinterPaperSize.mm58
          ? PaperSize.mm58
          : PaperSize.mm80;
      final legacyGen = Generator(escPaper, profile!);
      _buffer.addAll(legacyGen.image(grayscaleCanvas));
      // Generator.image mengubah alignment & line spacing internal; reset agar teks berikutnya sinkron
      _currentAlign = PosAlign.center;
      _buffer.addAll([0x1B, 0x32]); // ESC 2
      return;
    }

    // GS v 0 m xL xH yL yH d1...dk (standar mike42/escpos-php bitImage)
    final widthPx = grayscaleCanvas.width;
    final heightPx = grayscaleCanvas.height;
    final widthBytes = (widthPx + 7) ~/ 8;

    final packed = Uint8List(widthBytes * heightPx);
    for (int y = 0; y < heightPx; y++) {
      final rowOffset = y * widthBytes;
      for (int xByte = 0; xByte < widthBytes; xByte++) {
        int byteVal = 0;
        for (int bit = 0; bit < 8; bit++) {
          final x = xByte * 8 + bit;
          if (x < widthPx) {
            final pixel = grayscaleCanvas.getPixel(x, y);
            final luminance = img.getLuminance(pixel);
            if (luminance < 128) {
              byteVal |= (0x80 >> bit);
            }
          }
        }
        packed[rowOffset + xByte] = byteVal;
      }
    }

    _buffer.addAll([
      0x1D, 0x76, 0x30, 0x00, // GS v 0 m=0
      widthBytes & 0xFF, (widthBytes >> 8) & 0xFF, // xL xH
      heightPx & 0xFF, (heightPx >> 8) & 0xFF, // yL yH
    ]);
    _buffer.addAll(packed);
  }

  /// Cetak QR Code ESC/POS standar (GS ( k)
  void qrCode(String data, {QRSize size = QRSize.size4}) {
    _applyStyle(align: PosAlign.center, bold: false);
    final qr = QRCode(sanitizeText(data), size, QRCorrection.L);
    _buffer.addAll(qr.bytes);
  }

  /// Umpan kertas n baris (`ESC d n`), tidak mengirim command apa pun bila n <= 0
  void feed(int lines) {
    final clamped = lines.clamp(0, 255);
    if (clamped <= 0) return;
    _buffer.addAll([0x1B, 0x64, clamped]);
  }

  /// Potong kertas (`GS V 0` / `GS V 1`) tanpa menambahkan feed ekstra tersembunyi
  void cut({bool partial = false}) {
    _buffer.addAll([0x1D, 0x56, partial ? 0x01 : 0x00]);
  }

  /// Buka laci kasir (Pin 2 kick: ESC p 0 25 250)
  void drawer() {
    _buffer.addAll([0x1B, 0x70, 0x00, 0x19, 0xFA]);
  }

  List<int> build() => List<int>.unmodifiable(_buffer);
}
