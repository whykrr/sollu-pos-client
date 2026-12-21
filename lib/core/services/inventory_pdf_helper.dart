import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Shared compact A4 styling and formatting helpers for all POS inventory PDFs.
/// Designed to minimize paper consumption (~8mm margins, 8-9pt body, compact signatures)
/// while keeping printed text crisp and scannable.
class InventoryPdfHelper {
  InventoryPdfHelper._();

  static const pw.EdgeInsets compactPageMargin = pw.EdgeInsets.fromLTRB(
    22,
    20,
    22,
    24,
  );

  static String formatQty(double? val) {
    if (val == null) return '-';
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    return val.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
  }

  static String formatRupiah(double? val) {
    if (val == null) return '-';
    return NumberFormat.currency(
      locale: 'id_ID',
      symbol: 'Rp ',
      decimalDigits: 0,
    ).format(val);
  }

  static pw.Widget buildCompactHeader({
    required String outletName,
    String? outletAddress,
    String? outletPhone,
    required String title,
    required String subtitle,
  }) {
    final outletParts = <String>[
      if (outletAddress != null && outletAddress.trim().isNotEmpty)
        outletAddress.trim(),
      if (outletPhone != null && outletPhone.trim().isNotEmpty)
        'Telp: ${outletPhone.trim()}',
    ];

    return pw.Column(
      children: [
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    outletName,
                    style: pw.TextStyle(
                      fontSize: 12,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (outletParts.isNotEmpty)
                    pw.Text(
                      outletParts.join(' | '),
                      style: const pw.TextStyle(
                        fontSize: 7.5,
                        color: PdfColors.grey700,
                      ),
                    ),
                ],
              ),
            ),
            pw.SizedBox(width: 12),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  title,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.blue900,
                  ),
                ),
                pw.Text(
                  subtitle,
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 5),
        pw.Divider(color: PdfColors.grey500, thickness: 0.8),
        pw.SizedBox(height: 5),
      ],
    );
  }

  static pw.Widget buildCompactFooter(pw.Context context, {String? label}) {
    final printedAt = DateFormat('dd/MM/yyyy HH:mm').format(DateTime.now());
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 6),
      padding: const pw.EdgeInsets.only(top: 3),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            '${label ?? 'Sollu POS'} | Dicetak: $printedAt',
            style: const pw.TextStyle(fontSize: 6.8, color: PdfColors.grey600),
          ),
          pw.Text(
            'Halaman ${context.pageNumber} dari ${context.pagesCount}',
            style: const pw.TextStyle(fontSize: 6.8, color: PdfColors.grey600),
          ),
        ],
      ),
    );
  }

  static pw.Widget kvLine(String k, String v) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 1.8),
      child: pw.RichText(
        text: pw.TextSpan(
          style: const pw.TextStyle(fontSize: 8, color: PdfColors.black),
          children: [
            pw.TextSpan(
              text: '$k: ',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
            pw.TextSpan(text: v),
          ],
        ),
      ),
    );
  }

  static pw.Widget th(String text, {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 3),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget td(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2.8),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 7.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget itemCell(String name, String? subtitle, {String? note}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 4, vertical: 2.8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            name,
            style: pw.TextStyle(fontSize: 7.8, fontWeight: pw.FontWeight.bold),
          ),
          if (subtitle != null && subtitle.isNotEmpty)
            pw.Text(
              subtitle,
              style: const pw.TextStyle(
                fontSize: 6.7,
                color: PdfColors.grey600,
              ),
            ),
          if (note != null && note.isNotEmpty)
            pw.Text(
              'Catatan Gudang: $note',
              style: const pw.TextStyle(
                fontSize: 6.5,
                color: PdfColors.blueGrey700,
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget signatureBox({
    required String title,
    required String name,
    double width = 125,
  }) {
    return pw.Column(
      children: [
        pw.Text(title, style: const pw.TextStyle(fontSize: 8)),
        pw.SizedBox(height: 28),
        pw.Container(width: width, height: 0.7, color: PdfColors.grey700),
        pw.SizedBox(height: 2.5),
        pw.Text(
          name,
          style: pw.TextStyle(fontSize: 7.8, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }
}
