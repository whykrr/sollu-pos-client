import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';

/// Generates A4 Berita Acara PDF (parity with `resources/views/pdf/stock-adjustment.blade.php`)
/// and provides a compact thermal receipt summary builder.
class StockAdjustmentPdfService {
  static String formatQty(double? val) {
    if (val == null) return '-';
    if (val == val.roundToDouble()) {
      return val.toInt().toString();
    }
    return val.toStringAsFixed(2).replaceAll(RegExp(r'\.?0+$'), '');
  }

  /// Build A4 Berita Acara PDF bytes matching the Web DomPDF layout.
  static Future<Uint8List> buildBeritaAcaraPdf({
    required StockAdjustmentWithItems detail,
    required String outletName,
    String? outletAddress,
    String? outletPhone,
  }) async {
    final doc = pw.Document();
    final header = detail.header;
    final status = detail.statusEnum;
    final dateFmt = DateFormat('dd MMM yyyy HH:mm', 'id_ID');
    final showStockCols =
        status == AdjustmentStatus.approved ||
        status == AdjustmentStatus.voided;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
          // Header
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    outletName,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (outletAddress != null && outletAddress.isNotEmpty)
                    pw.Text(
                      outletAddress,
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                  if (outletPhone != null && outletPhone.isNotEmpty)
                    pw.Text(
                      'Telp: $outletPhone',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey700,
                      ),
                    ),
                ],
              ),
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Text(
                    'BERITA ACARA PENYESUAIAN STOK',
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'Nomor: ${header.adjustmentNumber}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Divider(color: PdfColors.grey400),
          pw.SizedBox(height: 10),

          // Metadata info table
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _kvLine('Nomor Referensi', header.adjustmentNumber),
                    _kvLine('Tanggal Dibuat', dateFmt.format(header.createdAt)),
                    _kvLine('Status', status.label),
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _kvLine('Outlet', header.outletName ?? outletName),
                    _kvLine('Dibuat Oleh', header.creatorName ?? '-'),
                    if (header.notes != null && header.notes!.isNotEmpty)
                      _kvLine('Catatan', header.notes!),
                    if (status == AdjustmentStatus.voided &&
                        header.voidReason != null &&
                        header.voidReason!.isNotEmpty)
                      _kvLine('Alasan Pembatalan', header.voidReason!),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),

          // Items Table
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.7),
            columnWidths: showStockCols
                ? {
                    0: const pw.FixedColumnWidth(26),
                    1: const pw.FlexColumnWidth(3.2),
                    2: const pw.FlexColumnWidth(1.6),
                    3: const pw.FlexColumnWidth(1.2),
                    4: const pw.FlexColumnWidth(1.2),
                    5: const pw.FlexColumnWidth(1.2),
                    6: const pw.FlexColumnWidth(2.0),
                  }
                : {
                    0: const pw.FixedColumnWidth(26),
                    1: const pw.FlexColumnWidth(3.5),
                    2: const pw.FlexColumnWidth(1.8),
                    3: const pw.FlexColumnWidth(1.5),
                    4: const pw.FlexColumnWidth(2.5),
                  },
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                children: [
                  _th('No', align: pw.TextAlign.center),
                  _th('Nama Barang'),
                  _th('Alasan'),
                  if (showStockCols)
                    _th('Stok Sebelum', align: pw.TextAlign.right),
                  _th('Perubahan', align: pw.TextAlign.right),
                  if (showStockCols)
                    _th('Stok Sesudah', align: pw.TextAlign.right),
                  _th('Catatan'),
                ],
              ),
              for (int i = 0; i < detail.items.length; i++)
                pw.TableRow(
                  children: [
                    _td('${i + 1}', align: pw.TextAlign.center),
                    pw.Padding(
                      padding: const pw.EdgeInsets.all(6),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            detail.items[i].itemName,
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Text(
                            'SKU: ${detail.items[i].sku ?? '-'} • ${detail.items[i].uom}',
                            style: const pw.TextStyle(
                              fontSize: 8,
                              color: PdfColors.grey600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _td(AdjustmentReason.labelOf(detail.items[i].reason)),
                    if (showStockCols)
                      _td(
                        formatQty(detail.items[i].stockBefore),
                        align: pw.TextAlign.right,
                      ),
                    _td(
                      '${detail.items[i].qtyChange > 0 ? '+' : ''}${formatQty(detail.items[i].qtyChange)}',
                      align: pw.TextAlign.right,
                      bold: true,
                    ),
                    if (showStockCols)
                      _td(
                        formatQty(detail.items[i].stockAfter),
                        align: pw.TextAlign.right,
                      ),
                    _td(detail.items[i].description ?? '-'),
                  ],
                ),
            ],
          ),

          pw.SizedBox(height: 36),

          // Signature blocks
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              _signatureBox(
                title: 'Dibuat Oleh,',
                name: header.creatorName ?? '(................................)',
              ),
              _signatureBox(
                title:
                    (status == AdjustmentStatus.approved ||
                        status == AdjustmentStatus.rejected ||
                        status == AdjustmentStatus.voided)
                    ? 'Disetujui / Diproses Oleh,'
                    : 'Mengetahui,',
                name:
                    header.approverName ?? '(................................)',
              ),
            ],
          ),
        ],
      ),
    );

    return doc.save();
  }

  /// Opens native print / save-as-PDF preview dialog (Windows, macOS, Android).
  static Future<void> previewOrPrintA4({
    required StockAdjustmentWithItems detail,
    required String outletName,
    String? outletAddress,
    String? outletPhone,
  }) async {
    final bytes = await buildBeritaAcaraPdf(
      detail: detail,
      outletName: outletName,
      outletAddress: outletAddress,
      outletPhone: outletPhone,
    );
    await Printing.layoutPdf(
      name: 'Penyesuaian_Stok_${detail.header.adjustmentNumber}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  /// Builds a compact 58mm/80mm thermal PDF summary for receipt printers.
  static Future<void> previewOrPrintThermal({
    required StockAdjustmentWithItems detail,
    required String outletName,
    String paperSize = '58mm',
  }) async {
    final is80mm = paperSize == '80mm';
    final pageFormat = is80mm ? PdfPageFormat.roll80 : PdfPageFormat.roll57;
    final doc = pw.Document();
    final header = detail.header;
    final dateFmt = DateFormat('dd/MM/yy HH:mm');

    doc.addPage(
      pw.Page(
        pageFormat: pageFormat,
        margin: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              outletName,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              'BUKTI PENYESUAIAN STOK',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(thickness: 0.5),
            pw.Text(
              'No: ${header.adjustmentNumber}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Tgl: ${dateFmt.format(header.createdAt)}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Status: ${detail.statusEnum.label}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Staf: ${header.creatorName ?? '-'}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            if (header.approverName != null &&
                header.approverName!.isNotEmpty)
              pw.Text(
                'Proses: ${header.approverName}',
                style: const pw.TextStyle(fontSize: 8),
              ),
            pw.Divider(thickness: 0.5),
            for (final item in detail.items) ...[
              pw.Text(
                item.itemName,
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    AdjustmentReason.labelOf(item.reason),
                    style: const pw.TextStyle(fontSize: 7.5),
                  ),
                  pw.Text(
                    '${item.qtyChange > 0 ? '+' : ''}${formatQty(item.qtyChange)} ${item.uom}',
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 3),
            ],
            pw.Divider(thickness: 0.5),
            if (header.notes != null && header.notes!.isNotEmpty)
              pw.Text(
                'Catatan: ${header.notes}',
                style: const pw.TextStyle(fontSize: 7.5),
              ),
            pw.SizedBox(height: 6),
            pw.Text(
              'Dicetak dari Sollu POS',
              textAlign: pw.TextAlign.center,
              style: const pw.TextStyle(fontSize: 7, color: PdfColors.grey600),
            ),
          ],
        ),
      ),
    );

    final bytes = await doc.save();
    await Printing.layoutPdf(
      name: 'Struk_Penyesuaian_${header.adjustmentNumber}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  static pw.Widget _kvLine(String k, String v) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 3),
      child: pw.RichText(
        text: pw.TextSpan(
          style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.black),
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

  static pw.Widget _th(String text, {pw.TextAlign align = pw.TextAlign.left}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _td(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Text(
        text,
        textAlign: align,
        style: pw.TextStyle(
          fontSize: 8.5,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }

  static pw.Widget _signatureBox({required String title, required String name}) {
    return pw.Column(
      children: [
        pw.Text(title, style: const pw.TextStyle(fontSize: 9.5)),
        pw.SizedBox(height: 46),
        pw.Container(width: 150, height: 0.8, color: PdfColors.grey700),
        pw.SizedBox(height: 4),
        pw.Text(
          name,
          style: pw.TextStyle(fontSize: 9.5, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }
}
