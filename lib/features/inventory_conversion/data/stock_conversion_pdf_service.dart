import 'dart:typed_data';

import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:sollu_pos_client/core/enums/stock_conversion_enums.dart';
import 'package:sollu_pos_client/features/inventory_conversion/domain/stock_conversion_models.dart';

/// Generates A4 Berita Acara PDF (1:1 parity with `conversion-detail.blade.php`)
/// and compact 58mm/80mm thermal summary while strictly enforcing Dual-Gate HPP visibility.
class StockConversionPdfService {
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

  /// Build A4 Berita Acara PDF bytes matching Cloud Web DomPDF layout.
  static Future<Uint8List> buildBeritaAcaraPdf({
    required StockConversionWithItems detail,
    required bool canViewHpp,
    required String outletName,
    String? outletAddress,
    String? outletPhone,
  }) async {
    await initializeDateFormatting('id_ID', null);
    final doc = pw.Document();
    final header = detail.header;
    final status = detail.statusEnum;
    final convType = detail.typeEnum;
    final isOneToOne = convType == StockConversionType.oneToOne;
    final isOneToMany = convType == StockConversionType.oneToMany;
    final dateFmt = DateFormat('dd MMM yyyy HH:mm', 'id_ID');
    final isPickingList = status == StockConversionStatus.requested;
    final showHppCols = canViewHpp && !isPickingList;
    final hasReceiptTracking =
        detail.modeEnum == StockConversionMode.withReceipt ||
        status == StockConversionStatus.waitingReceipt ||
        (isOneToOne
            ? detail.items.any((i) => i.qtyReceived > 0 || i.qtyDifference > 0)
            : detail.targetLines.any(
                (l) => l.qtyReceived > 0 || l.qtyDifference > 0,
              ));

    final grandTotalCost = isOneToOne
        ? detail.items.fold<double>(
            0.0,
            (sum, i) => sum + (i.totalSourceCost ?? 0.0),
          )
        : detail.sourceLines.fold<double>(
            0.0,
            (sum, l) => sum + (l.totalCost ?? 0.0),
          );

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
                    isPickingList
                        ? 'PICKING LIST KONVERSI STOK'
                        : 'BERITA ACARA KONVERSI STOK',
                    style: pw.TextStyle(
                      fontSize: 13,
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.blue900,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.Text(
                    'Nomor: ${header.conversionNumber}',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 10),
          pw.Divider(color: PdfColors.grey400),
          pw.SizedBox(height: 10),

          // Metadata info grid
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _kvLine('Nomor Referensi', header.conversionNumber),
                    _kvLine('Tipe Konversi', convType.label),
                    if (isOneToMany && detail.allocationMethodEnum != null)
                      _kvLine('Metode Alokasi', detail.allocationMethodEnum!.label),
                    _kvLine('Tanggal Dibuat', dateFmt.format(header.createdAt)),
                    _kvLine('Alur Dokumen', detail.modeEnum.label),
                    _kvLine(
                      'Jenis Inisiasi',
                      detail.initiationTypeEnum.label,
                    ),
                    _kvLine('Status', status.label),
                  ],
                ),
              ),
              pw.SizedBox(width: 16),
              pw.Expanded(
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _kvLine(
                      'Outlet Asal',
                      header.fromOutletName ?? outletName,
                    ),
                    _kvLine(
                      'Outlet Tujuan',
                      header.isCrossOutlet
                          ? (header.toOutletName ?? '-')
                          : '${header.fromOutletName ?? outletName} (Dalam Outlet)',
                    ),
                    _kvLine('Dibuat Oleh', header.creatorName ?? '-'),
                    if (header.notes != null && header.notes!.isNotEmpty)
                      _kvLine('Catatan', header.notes!),
                    if (status == StockConversionStatus.voided &&
                        header.voidReason != null &&
                        header.voidReason!.isNotEmpty)
                      _kvLine('Alasan Pembatalan', header.voidReason!),
                  ],
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 14),

          if (isOneToMany && header.yieldPercentage != null) ...[
            _buildYieldBanner(header.yieldPercentage!),
            pw.SizedBox(height: 12),
          ],

          // Items Table (1:1) vs Split Source/Target Tables (N:1 & 1:M)
          if (isOneToOne)
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.7),
              columnWidths: {
                0: const pw.FixedColumnWidth(24),
                1: const pw.FlexColumnWidth(2.6),
                2: const pw.FlexColumnWidth(1.2),
                3: const pw.FlexColumnWidth(2.6),
                4: const pw.FlexColumnWidth(1.2),
                if (hasReceiptTracking) 5: const pw.FlexColumnWidth(1.2),
                if (showHppCols)
                  (hasReceiptTracking ? 6 : 5): const pw.FlexColumnWidth(1.4),
                if (showHppCols)
                  (hasReceiptTracking ? 7 : 6): const pw.FlexColumnWidth(1.4),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                  children: [
                    _th('No', align: pw.TextAlign.center),
                    _th('Barang Sumber'),
                    _th(
                      isPickingList ? 'Qty Diminta' : 'Qty Sumber',
                      align: pw.TextAlign.right,
                    ),
                    _th('Barang Tujuan'),
                    _th('Qty Hasil', align: pw.TextAlign.right),
                    if (isPickingList) _th('Cek', align: pw.TextAlign.center),
                    if (hasReceiptTracking)
                      _th('Diterima', align: pw.TextAlign.right),
                    if (showHppCols)
                      _th('Nilai Sumber', align: pw.TextAlign.right),
                    if (showHppCols) _th('HPP / Unit', align: pw.TextAlign.right),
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
                              detail.items[i].sourceName,
                              style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              'Kode: ${detail.items[i].sourceCode ?? '-'}',
                              style: const pw.TextStyle(
                                fontSize: 7.5,
                                color: PdfColors.grey600,
                              ),
                            ),
                            if (detail.items[i].fulfillmentNote != null &&
                                detail.items[i].fulfillmentNote!.isNotEmpty)
                              pw.Text(
                                'Catatan Gudang: ${detail.items[i].fulfillmentNote}',
                                style: const pw.TextStyle(
                                  fontSize: 7.2,
                                  color: PdfColors.blueGrey700,
                                ),
                              ),
                          ],
                        ),
                      ),
                      _td(
                        detail.items[i].requestedSourceQty != null &&
                                (detail.items[i].requestedSourceQty! -
                                            detail.items[i].sourceQty)
                                        .abs() >
                                    0.0001
                            ? '${formatQty(detail.items[i].sourceQty)} ${detail.items[i].sourceUom}\n(Diminta: ${formatQty(detail.items[i].requestedSourceQty)})'
                            : '${formatQty(detail.items[i].sourceQty)} ${detail.items[i].sourceUom}',
                        align: pw.TextAlign.right,
                        bold: true,
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.all(6),
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              detail.items[i].targetName,
                              style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            pw.Text(
                              'Kode: ${detail.items[i].targetCode ?? '-'}',
                              style: const pw.TextStyle(
                                fontSize: 7.5,
                                color: PdfColors.grey600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _td(
                        detail.items[i].requestedTargetQty != null &&
                                (detail.items[i].requestedTargetQty! -
                                            detail.items[i].targetQty)
                                        .abs() >
                                    0.0001
                            ? '${formatQty(detail.items[i].targetQty)} ${detail.items[i].targetUom}\n(Diminta: ${formatQty(detail.items[i].requestedTargetQty)})'
                            : '${formatQty(detail.items[i].targetQty)} ${detail.items[i].targetUom}',
                        align: pw.TextAlign.right,
                        bold: true,
                      ),
                      if (isPickingList)
                        _td('[ ] _____', align: pw.TextAlign.center),
                      if (hasReceiptTracking)
                        _td(
                          detail.items[i].qtyReceived > 0 ||
                                  status == StockConversionStatus.completed
                              ? '${formatQty(detail.items[i].qtyReceived)} ${detail.items[i].targetUom}'
                              : '-',
                          align: pw.TextAlign.right,
                        ),
                      if (showHppCols)
                        _td(
                          formatRupiah(detail.items[i].totalSourceCost),
                          align: pw.TextAlign.right,
                        ),
                      if (showHppCols)
                        _td(
                          formatRupiah(detail.items[i].targetUnitCost),
                          align: pw.TextAlign.right,
                        ),
                    ],
                  ),
              ],
            )
          else ...[
            pw.Text(
              '1. Barang Sumber (Stok Keluar)',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.7),
              columnWidths: {
                0: const pw.FixedColumnWidth(24),
                1: const pw.FlexColumnWidth(3.2),
                2: const pw.FlexColumnWidth(1.4),
                if (showHppCols) 3: const pw.FlexColumnWidth(1.4),
                if (showHppCols) 4: const pw.FlexColumnWidth(1.5),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                  children: [
                    _th('No', align: pw.TextAlign.center),
                    _th('Barang Sumber'),
                    _th('Qty Keluar', align: pw.TextAlign.right),
                    if (isPickingList) _th('Cek', align: pw.TextAlign.center),
                    if (showHppCols) _th('HPP / Unit', align: pw.TextAlign.right),
                    if (showHppCols) _th('Total HPP', align: pw.TextAlign.right),
                  ],
                ),
                for (int i = 0; i < detail.sourceLines.length; i++)
                  pw.TableRow(
                    children: [
                      _td('${i + 1}', align: pw.TextAlign.center),
                      _itemCell(
                        detail.sourceLines[i].name,
                        detail.sourceLines[i].code,
                        note: detail.sourceLines[i].fulfillmentNote,
                      ),
                      _td(
                        detail.sourceLines[i].qtyRequested != null &&
                                (detail.sourceLines[i].qtyRequested! -
                                            detail.sourceLines[i].qty)
                                        .abs() >
                                    0.0001
                            ? '${formatQty(detail.sourceLines[i].qty)} ${detail.sourceLines[i].uom}\n(Diminta: ${formatQty(detail.sourceLines[i].qtyRequested)})'
                            : '${formatQty(detail.sourceLines[i].qty)} ${detail.sourceLines[i].uom}',
                        align: pw.TextAlign.right,
                        bold: true,
                      ),
                      if (isPickingList)
                        _td('[ ] _____', align: pw.TextAlign.center),
                      if (showHppCols)
                        _td(
                          formatRupiah(detail.sourceLines[i].unitCost),
                          align: pw.TextAlign.right,
                        ),
                      if (showHppCols)
                        _td(
                          formatRupiah(detail.sourceLines[i].totalCost),
                          align: pw.TextAlign.right,
                        ),
                    ],
                  ),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Text(
              '2. Barang Tujuan (Stok Masuk)',
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 4),
            pw.Table(
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.7),
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(color: PdfColors.grey100),
                  children: [
                    _th('No', align: pw.TextAlign.center),
                    _th('Barang Tujuan'),
                    if (isOneToMany) _th('Faktor', align: pw.TextAlign.right),
                    if (isOneToMany) _th('Porsi', align: pw.TextAlign.right),
                    _th('Qty Hasil', align: pw.TextAlign.right),
                    if (hasReceiptTracking)
                      _th('Diterima', align: pw.TextAlign.right),
                    if (showHppCols) _th('HPP / Unit', align: pw.TextAlign.right),
                    if (showHppCols) _th('Total HPP', align: pw.TextAlign.right),
                  ],
                ),
                for (int i = 0; i < detail.targetLines.length; i++)
                  pw.TableRow(
                    children: [
                      _td('${i + 1}', align: pw.TextAlign.center),
                      _itemCell(
                        detail.targetLines[i].name,
                        detail.targetLines[i].code,
                      ),
                      if (isOneToMany)
                        _td(
                          detail.targetLines[i].conversionFactor != null
                              ? '1 : ${formatQty(detail.targetLines[i].conversionFactor)}'
                              : '-',
                          align: pw.TextAlign.right,
                        ),
                      if (isOneToMany)
                        _td(
                          detail.targetLines[i].costAllocationRatio != null
                              ? '${(detail.targetLines[i].costAllocationRatio! * 100).toStringAsFixed(1)}%'
                              : '-',
                          align: pw.TextAlign.right,
                        ),
                      _td(
                        '${formatQty(detail.targetLines[i].qty)} ${detail.targetLines[i].uom}',
                        align: pw.TextAlign.right,
                        bold: true,
                      ),
                      if (hasReceiptTracking)
                        _td(
                          detail.targetLines[i].qtyReceived > 0 ||
                                  status == StockConversionStatus.completed
                              ? '${formatQty(detail.targetLines[i].qtyReceived)} ${detail.targetLines[i].uom}'
                              : '-',
                          align: pw.TextAlign.right,
                        ),
                      if (showHppCols)
                        _td(
                          formatRupiah(detail.targetLines[i].unitCost),
                          align: pw.TextAlign.right,
                        ),
                      if (showHppCols)
                        _td(
                          formatRupiah(detail.targetLines[i].totalCost),
                          align: pw.TextAlign.right,
                        ),
                    ],
                  ),
              ],
            ),
          ],

          if (showHppCols && grandTotalCost > 0) ...[
            pw.SizedBox(height: 10),
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Text(
                'Total Nilai Pokok Konversi: ${formatRupiah(grandTotalCost)}',
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
            ),
          ],

          pw.SizedBox(height: 36),

          // Signature blocks
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              _signatureBox(
                title: 'Dibuat Oleh,',
                name: header.creatorName ?? '(................................)',
              ),
              if (header.requiresApproval)
                _signatureBox(
                  title: 'Disetujui Oleh,',
                  name:
                      header.approverName ?? '(................................)',
                ),
              _signatureBox(
                title: 'Diterima Oleh,',
                name:
                    header.receiverName ??
                    (status == StockConversionStatus.completed
                        ? (header.approverName ??
                              header.creatorName ??
                              '(................................)')
                        : '(................................)'),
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
    required StockConversionWithItems detail,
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
      name: 'Konversi_Stok_${detail.header.conversionNumber}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  /// Builds a compact 58mm/80mm thermal PDF summary for receipt printers.
  static Future<void> previewOrPrintThermal({
    required StockConversionWithItems detail,
    required bool canViewHpp,
    required String outletName,
    String paperSize = '58mm',
  }) async {
    final is80mm = paperSize == '80mm';
    final pageFormat = is80mm ? PdfPageFormat.roll80 : PdfPageFormat.roll57;
    final isPickingList = detail.statusEnum == StockConversionStatus.requested;
    final effectiveShowHpp = canViewHpp && !isPickingList;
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
              isPickingList ? 'PICKING LIST KONVERSI' : 'BUKTI KONVERSI STOK',
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
            ),
            pw.Divider(thickness: 0.5),
            pw.Text(
              'No: ${header.conversionNumber}',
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
              header.isCrossOutlet
                  ? 'Rute: ${header.fromOutletName ?? '-'} -> ${header.toOutletName ?? '-'}'
                  : 'Outlet: ${header.fromOutletName ?? outletName}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Text(
              'Staf: ${header.creatorName ?? '-'}',
              style: const pw.TextStyle(fontSize: 8),
            ),
            pw.Divider(thickness: 0.5),
            if (detail.typeEnum == StockConversionType.oneToOne)
              for (final item in detail.items) ...[
                pw.Text(
                  '${item.sourceName} -> ${item.targetName}',
                  style: pw.TextStyle(
                    fontSize: 8,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '-${formatQty(item.sourceQty)} ${item.sourceUom}',
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                    pw.Text(
                      '+${formatQty(item.targetQty)} ${item.targetUom}',
                      style: pw.TextStyle(
                        fontSize: 8,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (isPickingList)
                  pw.Text(
                    '[ ] Cek fisik: _______',
                    style: const pw.TextStyle(
                      fontSize: 6.8,
                      color: PdfColors.grey700,
                    ),
                  ),
                if (effectiveShowHpp && item.totalSourceCost != null)
                  pw.Text(
                    'HPP: ${formatRupiah(item.totalSourceCost)}',
                    style: const pw.TextStyle(
                      fontSize: 7,
                      color: PdfColors.grey700,
                    ),
                  ),
                pw.SizedBox(height: 3),
              ]
            else ...[
              pw.Text(
                'SUMBER (${detail.typeEnum.shortLabel}):',
                style: pw.TextStyle(
                  fontSize: 7.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              for (final line in detail.sourceLines)
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Expanded(
                      child: pw.Text(
                        line.name,
                        style: const pw.TextStyle(fontSize: 7.5),
                      ),
                    ),
                    pw.Text(
                      '-${formatQty(line.qty)} ${line.uom}',
                      style: const pw.TextStyle(fontSize: 7.5),
                    ),
                  ],
                ),
              pw.SizedBox(height: 3),
              pw.Text(
                'HASIL:',
                style: pw.TextStyle(
                  fontSize: 7.5,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              for (final line in detail.targetLines)
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Expanded(
                          child: pw.Text(
                            line.name,
                            style: pw.TextStyle(
                              fontSize: 7.5,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.Text(
                          '+${formatQty(line.qty)} ${line.uom}',
                          style: pw.TextStyle(
                            fontSize: 7.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    if (effectiveShowHpp && line.unitCost != null)
                      pw.Text(
                        'HPP/unit: ${formatRupiah(line.unitCost)}',
                        style: const pw.TextStyle(
                          fontSize: 6.8,
                          color: PdfColors.grey700,
                        ),
                      ),
                  ],
                ),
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
      name: 'Struk_Konversi_${header.conversionNumber}.pdf',
      onLayout: (_) async => bytes,
    );
  }

  static pw.Widget _buildYieldBanner(double yieldPct) {
    final isOver = yieldPct > 100.5;
    final isUnder = yieldPct < 99.5;
    final bg = isOver
        ? PdfColors.amber50
        : (isUnder ? PdfColors.blue50 : PdfColors.green50);
    final border = isOver
        ? PdfColors.amber300
        : (isUnder ? PdfColors.blue200 : PdfColors.green300);
    final text = isOver
        ? 'Peringatan: Total hasil pecahan melebihi estimasi sumber (${yieldPct.toStringAsFixed(2)}%).'
        : (isUnder
              ? 'Total hasil pecahan ${yieldPct.toStringAsFixed(2)}% dari estimasi sumber (susut normal terserap proporsional).'
              : 'Total hasil pecahan pas 100% (${yieldPct.toStringAsFixed(2)}%) sesuai estimasi sumber.');
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: pw.BoxDecoration(
        color: bg,
        border: pw.Border.all(color: border, width: 0.7),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Text(
        text,
        style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  static pw.Widget _itemCell(String name, String? code, {String? note}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            name,
            style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
          ),
          pw.Text(
            'Kode: ${code ?? '-'}',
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
        pw.Container(width: 140, height: 0.8, color: PdfColors.grey700),
        pw.SizedBox(height: 4),
        pw.Text(
          name,
          style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }
}
