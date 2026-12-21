import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:sollu_pos_client/core/enums/stock_adjustment_enums.dart';
import 'package:sollu_pos_client/core/services/inventory_pdf_helper.dart';
import 'package:sollu_pos_client/features/inventory_adjustment/domain/stock_adjustment_models.dart';

/// Generates compact A4 Berita Acara PDF (parity with `resources/views/pdf/stock-adjustment.blade.php`)
/// and provides a compact thermal receipt summary builder.
class StockAdjustmentPdfService {
  static String formatQty(double? val) => InventoryPdfHelper.formatQty(val);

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
        margin: InventoryPdfHelper.compactPageMargin,
        footer: (context) =>
            InventoryPdfHelper.buildCompactFooter(context, label: outletName),
        build: (context) => [
          InventoryPdfHelper.buildCompactHeader(
            outletName: outletName,
            outletAddress: outletAddress,
            outletPhone: outletPhone,
            title: 'BERITA ACARA PENYESUAIAN STOK',
            subtitle: 'Nomor: ${header.adjustmentNumber}',
          ),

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
              pw.SizedBox(width: 12),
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
          pw.SizedBox(height: 8),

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
                    InventoryPdfHelper.itemCell(
                      detail.items[i].itemName,
                      'SKU: ${detail.items[i].sku ?? '-'} | ${detail.items[i].uom}',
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

          pw.SizedBox(height: 14),

          // Signature blocks
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              _signatureBox(
                title: 'Dibuat Oleh,',
                name: header.creatorName ?? '(........................)',
              ),
              _signatureBox(
                title:
                    (status == AdjustmentStatus.approved ||
                        status == AdjustmentStatus.rejected ||
                        status == AdjustmentStatus.voided)
                    ? 'Disetujui / Diproses Oleh,'
                    : 'Mengetahui,',
                name: header.approverName ?? '(........................)',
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

  static pw.Widget _kvLine(String k, String v) =>
      InventoryPdfHelper.kvLine(k, v);

  static pw.Widget _th(String text, {pw.TextAlign align = pw.TextAlign.left}) =>
      InventoryPdfHelper.th(text, align: align);

  static pw.Widget _td(
    String text, {
    pw.TextAlign align = pw.TextAlign.left,
    bool bold = false,
  }) => InventoryPdfHelper.td(text, align: align, bold: bold);

  static pw.Widget _signatureBox({
    required String title,
    required String name,
  }) => InventoryPdfHelper.signatureBox(title: title, name: name, width: 135);
}
