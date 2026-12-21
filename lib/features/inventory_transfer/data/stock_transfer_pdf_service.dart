import 'dart:typed_data';

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:sollu_pos_client/core/enums/stock_transfer_enums.dart';
import 'package:sollu_pos_client/features/inventory_transfer/domain/stock_transfer_models.dart';

/// Generates A4 Berita Acara / Surat Jalan Mutasi Stok PDF (1:1 parity with `transfer-detail.blade.php`)
/// and compact thermal receipt summary while enforcing Dual-Gate HPP visibility.
class StockTransferPdfService {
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

  static Future<Uint8List> buildBeritaAcaraPdf({
    required StockTransferWithItems detail,
    required bool canViewHpp,
    required String outletName,
    String? outletAddress,
    String? outletPhone,
  }) async {
    await initializeDateFormatting('id_ID', null);
    final doc = pw.Document();
    final header = detail.header;
    final status = detail.statusEnum;
    final mode = detail.modeEnum;
    final dateFmt = DateFormat('dd MMM yyyy HH:mm', 'id_ID');
    final isReceived = detail.isReceived;
    final isPickingList = status == StockTransferStatus.requested;
    final effectiveShowHpp = canViewHpp && !isPickingList;
    final hasPartialQty = detail.items.any(
      (i) => i.qtyRequested != null && (i.qtyRequested! - i.qty).abs() > 0.0001,
    );
    final hasDiscrepancy = detail.items.any((i) => i.qtyDifference > 0);
    final totalQty = detail.items.fold<double>(0.0, (s, i) => s + i.qty);
    final totalRequested = detail.items.fold<double>(
      0.0,
      (s, i) => s + (i.qtyRequested ?? i.qty),
    );
    final totalReceived = detail.items.fold<double>(
      0.0,
      (s, i) => s + i.qtyReceived,
    );
    final totalDiff = detail.items.fold<double>(
      0.0,
      (s, i) => s + i.qtyDifference,
    );
    final totalHppValue = effectiveShowHpp
        ? detail.items.fold<double>(
            0.0,
            (s, i) => s + (i.totalCost ?? (i.qty * (i.unitCost ?? 0.0))),
          )
        : 0.0;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (context) => [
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
                    isPickingList
                        ? 'PICKING LIST / DAFTAR PENGAMBILAN BARANG'
                        : 'BUKTI MUTASI STOK',
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'Nomor: ${header.transferNumber}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Divider(color: PdfColors.grey400),
          pw.SizedBox(height: 10),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _kvLine('Dari Outlet', header.fromOutletName ?? '-'),
                    _kvLine('Ke Outlet', header.toOutletName ?? '-'),
                    _kvLine('Metode Mutasi', mode.label),
                    _kvLine(
                      'Jenis Inisiasi',
                      detail.initiationTypeEnum.label,
                    ),
                    if (header.notes != null && header.notes!.isNotEmpty)
                      _kvLine('Catatan', header.notes!),
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _kvLine('Status', status.label),
                    _kvLine(
                      'Tanggal Dibuat',
                      dateFmt.format(header.createdAt.toLocal()),
                    ),
                    _kvLine('Dibuat Oleh', header.requesterName ?? '-'),
                    if (header.shippedAt != null)
                      _kvLine(
                        'Dikirim',
                        '${dateFmt.format(header.shippedAt!.toLocal())} (${header.shipperName ?? '-'})',
                      ),
                    if (header.receivedAt != null)
                      _kvLine(
                        'Diterima',
                        '${dateFmt.format(header.receivedAt!.toLocal())} (${header.receiverName ?? '-'})',
                      ),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 14),
          pw.Table(
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.6),
            children: [
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey200),
                children: [
                  _th('No', align: pw.TextAlign.center),
                  _th('Nama Item'),
                  _th('Satuan', align: pw.TextAlign.center),
                  if (hasPartialQty)
                    _th('Qty Diminta', align: pw.TextAlign.right),
                  _th(
                    isPickingList ? 'Qty Diminta' : 'Qty Kirim',
                    align: pw.TextAlign.right,
                  ),
                  if (isPickingList) _th('Cek', align: pw.TextAlign.center),
                  if (isReceived) _th('Qty Terima', align: pw.TextAlign.right),
                  if (isReceived && hasDiscrepancy)
                    _th('Selisih', align: pw.TextAlign.right),
                  if (effectiveShowHpp)
                    _th('HPP / Unit', align: pw.TextAlign.right),
                  if (effectiveShowHpp)
                    _th('Total Nilai', align: pw.TextAlign.right),
                ],
              ),
              for (var i = 0; i < detail.items.length; i++)
                pw.TableRow(
                  children: [
                    _td('${i + 1}', align: pw.TextAlign.center),
                    _itemCell(
                      detail.items[i].name,
                      detail.items[i].sku,
                      note: detail.items[i].fulfillmentNote,
                    ),
                    _td(detail.items[i].uom, align: pw.TextAlign.center),
                    if (hasPartialQty)
                      _td(
                        formatQty(
                          detail.items[i].qtyRequested ?? detail.items[i].qty,
                        ),
                        align: pw.TextAlign.right,
                      ),
                    _td(
                      formatQty(detail.items[i].qty),
                      align: pw.TextAlign.right,
                    ),
                    if (isPickingList)
                      _td('[ ] _____', align: pw.TextAlign.center),
                    if (isReceived)
                      _td(
                        formatQty(detail.items[i].qtyReceived),
                        align: pw.TextAlign.right,
                      ),
                    if (isReceived && hasDiscrepancy)
                      _td(
                        formatQty(detail.items[i].qtyDifference),
                        align: pw.TextAlign.right,
                      ),
                    if (effectiveShowHpp)
                      _td(
                        detail.items[i].unitCost != null
                            ? formatRupiah(detail.items[i].unitCost)
                            : '-',
                        align: pw.TextAlign.right,
                      ),
                    if (effectiveShowHpp)
                      _td(
                        detail.items[i].unitCost != null
                            ? formatRupiah(
                                detail.items[i].totalCost ??
                                    (detail.items[i].qty *
                                        detail.items[i].unitCost!),
                              )
                            : '-',
                        align: pw.TextAlign.right,
                      ),
                  ],
                ),
              pw.TableRow(
                decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                children: [
                  _td(''),
                  _td('TOTAL', bold: true),
                  _td(''),
                  if (hasPartialQty)
                    _td(
                      formatQty(totalRequested),
                      align: pw.TextAlign.right,
                      bold: true,
                    ),
                  _td(
                    formatQty(totalQty),
                    align: pw.TextAlign.right,
                    bold: true,
                  ),
                  if (isPickingList) _td(''),
                  if (isReceived)
                    _td(
                      formatQty(totalReceived),
                      align: pw.TextAlign.right,
                      bold: true,
                    ),
                  if (isReceived && hasDiscrepancy)
                    _td(
                      formatQty(totalDiff),
                      align: pw.TextAlign.right,
                      bold: true,
                    ),
                  if (effectiveShowHpp) _td(''),
                  if (effectiveShowHpp)
                    _td(
                      formatRupiah(totalHppValue),
                      align: pw.TextAlign.right,
                      bold: true,
                    ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 28),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              _signatureBox(
                title: 'Dibuat Oleh,',
                name: header.requesterName ?? '(....................)',
              ),
              _signatureBox(
                title: 'Disetujui Oleh,',
                name: header.approverName ?? '(....................)',
              ),
              _signatureBox(
                title: 'Diterima Oleh,',
                name: header.receiverName ?? '(....................)',
              ),
            ],
          ),
        ],
      ),
    );

    return doc.save();
  }

  static Future<void> previewAndPrintBeritaAcara({
    required StockTransferWithItems detail,
    required bool canViewHpp,
    required String outletName,
    String? outletAddress,
    String? outletPhone,
  }) async {
    final bytes = await buildBeritaAcaraPdf(
      detail: detail,
      canViewHpp: canViewHpp,
      outletName: outletName,
      outletAddress: outletAddress,
      outletPhone: outletPhone,
    );
    await Printing.layoutPdf(
      name: 'Mutasi_Stok_${detail.header.transferNumber}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  static Future<void> printThermalSummary({
    required StockTransferWithItems detail,
    required bool canViewHpp,
    required String outletName,
    String paperSize = '58mm',
  }) async {
    await initializeDateFormatting('id_ID', null);
    final doc = pw.Document();
    final header = detail.header;
    final width = paperSize == '80mm'
        ? 80 * PdfPageFormat.mm
        : 58 * PdfPageFormat.mm;
    final dateFmt = DateFormat('dd/MM/yy HH:mm', 'id_ID');
    final isPickingList = detail.statusEnum == StockTransferStatus.requested;
    final effectiveShowHpp = canViewHpp && !isPickingList;
    final totalHppValue = effectiveShowHpp
        ? detail.items.fold<double>(
            0.0,
            (s, i) => s + (i.totalCost ?? (i.qty * (i.unitCost ?? 0.0))),
          )
        : 0.0;

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat(
          width,
          double.infinity,
          marginAll: 4 * PdfPageFormat.mm,
        ),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Text(
              outletName,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
            pw.Text(
              isPickingList ? 'PICKING LIST MUTASI' : 'BUKTI MUTASI STOK',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(thickness: 0.5),
            pw.Text(
              'No: ${header.transferNumber}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Tgl: ${dateFmt.format(header.createdAt.toLocal())}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Dari: ${header.fromOutletName ?? '-'}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Ke: ${header.toOutletName ?? '-'}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Status: ${detail.statusEnum.label}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Divider(thickness: 0.5),
            for (final item in detail.items)
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 3),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            item.name,
                            style: pw.TextStyle(
                              fontSize: 7.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Text(
                          '${formatQty(item.qty)} ${item.uom}',
                          style: const pw.TextStyle(fontSize: 7.5),
                        ),
                      ],
                    ),
                    if (item.qtyRequested != null &&
                        (item.qtyRequested! - item.qty).abs() > 0.0001)
                      pw.Text(
                        'Diminta: ${formatQty(item.qtyRequested)} | Kirim: ${formatQty(item.qty)} ${item.uom}',
                        style: const pw.TextStyle(
                          fontSize: 6.8,
                          color: PdfColors.grey700,
                        ),
                      ),
                    if (item.fulfillmentNote != null &&
                        item.fulfillmentNote!.isNotEmpty)
                      pw.Text(
                        'Ket: ${item.fulfillmentNote}',
                        style: const pw.TextStyle(
                          fontSize: 6.6,
                          color: PdfColors.grey700,
                        ),
                      ),
                    if (isPickingList)
                      pw.Text(
                        '[ ] Cek fisik: _______',
                        style: const pw.TextStyle(
                          fontSize: 6.8,
                          color: PdfColors.grey700,
                        ),
                      ),
                    if (detail.isReceived)
                      pw.Text(
                        'Diterima: ${formatQty(item.qtyReceived)} ${item.uom}${item.qtyDifference > 0 ? ' (Selisih ${formatQty(item.qtyDifference)})' : ''}',
                        style: const pw.TextStyle(
                          fontSize: 7,
                          color: PdfColors.grey700,
                        ),
                      ),
                    if (effectiveShowHpp && item.unitCost != null)
                      pw.Text(
                        'HPP: ${formatRupiah(item.unitCost)} | Sub: ${formatRupiah(item.totalCost ?? (item.qty * item.unitCost!))}',
                        style: const pw.TextStyle(
                          fontSize: 6.8,
                          color: PdfColors.grey700,
                        ),
                      ),
                  ],
                ),
              ),
            if (effectiveShowHpp) ...[
              pw.Divider(thickness: 0.5),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Total Nilai HPP',
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    formatRupiah(totalHppValue),
                    style: pw.TextStyle(
                      fontSize: 8,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
            if (header.notes != null && header.notes!.isNotEmpty) ...[
              pw.Divider(thickness: 0.5),
              pw.Text(
                'Catatan: ${header.notes}',
                style: const pw.TextStyle(fontSize: 7.5),
              ),
            ],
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
      name: 'Struk_Mutasi_${header.transferNumber}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  static pw.Widget _itemCell(String name, String? sku, {String? note}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            name,
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
          if (sku != null && sku.isNotEmpty)
            pw.Text(
              'SKU: $sku',
              style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600),
            ),
          if (note != null && note.isNotEmpty)
            pw.Text(
              'Catatan Gudang: $note',
              style: const pw.TextStyle(fontSize: 7.2, color: PdfColors.blueGrey700),
            ),
        ],
      ),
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
        pw.Container(width: 120, height: 0.8, color: PdfColors.grey700),
        pw.SizedBox(height: 4),
        pw.Text(
          name,
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }
}
