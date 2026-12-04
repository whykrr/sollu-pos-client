import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/models/printer_model.dart';
import 'package:sollu_pos_client/core/services/esc_pos_receipt_builder.dart';
import 'package:sollu_pos_client/core/services/printer_service.dart';
import 'package:sollu_pos_client/features/pos/data/transaction_repository.dart';
import 'package:sollu_pos_client/features/shift/data/shift_repository.dart';

bool _containsSequence(List<int> haystack, List<int> needle) {
  if (needle.isEmpty || haystack.length < needle.length) return false;
  for (int i = 0; i <= haystack.length - needle.length; i++) {
    bool match = true;
    for (int j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        match = false;
        break;
      }
    }
    if (match) return true;
  }
  return false;
}

TransactionDetailData _buildSampleDetail() {
  final now = DateTime(2026, 10, 9, 14, 41);
  final tx = Transaction(
    id: 'tx-1',
    outletId: 'outlet-1',
    channel: 'pos',
    type: 'walk_in',
    transactionNumber: 'TRX/2026/10/0007',
    subtotal: 162200.0,
    total: 162200.0,
    paymentStatus: 'paid',
    status: 'completed',
    taxAmount: 0.0,
    discountAmount: 0.0,
    serviceChargeAmount: 0.0,
    shippingFee: 0.0,
    isOffline: true,
    syncStatus: 'synced',
    syncAttempts: 0,
    createdAt: now,
  );

  final items = [
    TransactionItem(
      id: 'item-1',
      transactionId: 'tx-1',
      productName: 'Buavita Jeruk 250ml',
      price: 8200.0,
      qty: 1.0,
      subtotal: 8200.0,
      discountAmount: 0.0,
      createdAt: now,
    ),
    TransactionItem(
      id: 'item-2',
      transactionId: 'tx-1',
      productName: 'Token Listrik 100k',
      price: 102000.0,
      qty: 1.0,
      subtotal: 102000.0,
      discountAmount: 0.0,
      createdAt: now,
    ),
    TransactionItem(
      id: 'item-3',
      transactionId: 'tx-1',
      productName: 'Token Listrik 50k',
      price: 52000.0,
      qty: 1.0,
      subtotal: 52000.0,
      discountAmount: 0.0,
      createdAt: now,
    ),
  ];

  final payment = TransactionPayment(
    id: 'pay-1',
    transactionId: 'tx-1',
    amount: 162200.0,
    changeAmount: 0.0,
    paidAt: now,
  );

  const paymentMethod = PaymentMethod(
    id: 'method-1',
    name: 'Tunai',
    type: 'cash',
    referencePolicy: 'hidden',
    openCashDrawer: true,
    isSystem: true,
    isActive: true,
  );

  return TransactionDetailData(
    transaction: tx,
    items: items,
    modifiersByItemId: {},
    payments: [payment],
    paymentMethod: paymentMethod,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Analyze generateTransactionReceiptBytes output with logo GS v 0 and clean word-wrap', () async {
    final detail = _buildSampleDetail();
    const config = PrinterConfig(
      name: 'POS58',
      address: 'POS58',
      connectionType: PrinterConnectionType.system,
      paperSize: PrinterPaperSize.mm58,
      autoCut: false,
    );

    final service = PrinterService();
    final logoFile = File('img/logo-colored.png');
    final logoBytes = await logoFile.readAsBytes();

    final bytes = await service.generateTransactionReceiptBytes(
      detail: detail,
      config: config,
      outletName: 'SM Central',
      outletAddress: 'Jl. Medan Merdeka Selatan 57, Kota Malang',
      outletPhone: '081122334455',
      cashierName: 'Wahyu Kristiawan',
      logoBytes: logoBytes,
      outletSetting: {
        'header_notes': 'Terima kasih atas kunjungan Anda!',
        'footer_notes': 'Barang yang sudah dibeli tidak dapat ditukar atau dikembalikan.',
        'show_address': true,
        'show_phone': true,
        'show_cashier_name': true,
        'show_order_type': true,
        'show_logo': true,
      },
    );

    final text = latin1.decode(bytes, allowInvalid: true);
    expect(text, contains('SM Central'));
    // Word-wrap bersih 32 karakter: 'Jl. Medan Merdeka Selatan 57,' + '\n' + 'Kota Malang'
    expect(text, contains('Jl. Medan Merdeka Selatan 57,\nKota Malang'));
    expect(text, contains('Subtotal'));
    expect(text, contains('TOTAL'));
    // Memastikan Font A (ESC M 0) dan logo raster GS v 0 dipancarkan
    expect(_containsSequence(bytes, [0x1B, 0x4D, 0x00]), isTrue);
    expect(_containsSequence(bytes, [0x1D, 0x76, 0x30, 0x00]), isTrue);
    // Memastikan default feedLines (3) dipancarkan di akhir (ESC d 3)
    expect(_containsSequence(bytes, [0x1B, 0x64, 0x03]), isTrue);
  });

  test('generateTransactionReceiptBytes with show_logo: false produces light pure text payload without ESC \$ or FS .', () async {
    final detail = _buildSampleDetail();
    const config = PrinterConfig(
      name: 'POS58',
      address: 'POS58',
      connectionType: PrinterConnectionType.system,
      paperSize: PrinterPaperSize.mm58,
      autoCut: false,
    );

    final service = PrinterService();

    final bytes = await service.generateTransactionReceiptBytes(
      detail: detail,
      config: config,
      outletName: 'SM Central',
      outletAddress: 'Jl. Medan Merdeka Selatan 57, Kota Malang',
      outletPhone: '081122334455',
      cashierName: 'Wahyu Kristiawan',
      logoBytes: null,
      outletSetting: {
        'show_logo': false,
        'show_address': true,
        'show_phone': true,
        'show_cashier_name': true,
      },
    );

    expect(bytes.length, lessThan(1500));
    // Tidak boleh ada ESC $ (0x1B 0x24) maupun FS . (0x1C 0x2E) ala esc_pos_utils_plus
    expect(_containsSequence(bytes, [0x1B, 0x24]), isFalse);
    expect(_containsSequence(bytes, [0x1C, 0x2E]), isFalse);

    final text = latin1.decode(bytes, allowInvalid: true);
    final smIndex = text.indexOf('SM Central');
    expect(smIndex, isNot(-1));
    expect(smIndex, lessThan(50));

    // Verifikasi baris kolom terformat presisi 32 karakter (Font A 58mm)
    final lines = text.split('\n');
    final subtotalLine = lines.firstWhere((l) => l.contains('Subtotal'));
    expect(subtotalLine.endsWith('Rp 162.200'), isTrue);
    expect(subtotalLine.length, equals(32));

    final hrLine = lines.firstWhere((l) => l.startsWith('---'));
    expect(hrLine.length, equals(32));
  });

  test('Dynamic feedLines and autoCut do not inject hidden 5-line extra feed', () async {
    final detail = _buildSampleDetail();
    final service = PrinterService();

    // feedLines: 0 tanpa autoCut -> tidak boleh ada ESC d
    final bytesNoFeed = await service.generateTransactionReceiptBytes(
      detail: detail,
      config: const PrinterConfig(
        name: 'POS58',
        address: 'POS58',
        paperSize: PrinterPaperSize.mm58,
        feedLines: 0,
        autoCut: false,
      ),
      outletName: 'SM Central',
      outletSetting: {'show_logo': false},
    );
    expect(_containsSequence(bytesNoFeed, [0x1B, 0x64]), isFalse);

    // feedLines: 2 + autoCut: true -> harus diakhiri persis [0x1B, 0x64, 0x02, 0x1D, 0x56, 0x00]
    final bytesCut = await service.generateTransactionReceiptBytes(
      detail: detail,
      config: const PrinterConfig(
        name: 'POS58',
        address: 'POS58',
        paperSize: PrinterPaperSize.mm58,
        feedLines: 2,
        autoCut: true,
      ),
      outletName: 'SM Central',
      outletSetting: {'show_logo': false},
    );
    expect(
      bytesCut.sublist(bytesCut.length - 6),
      equals([0x1B, 0x64, 0x02, 0x1D, 0x56, 0x00]),
    );
  });

  test('bitImageColumn mode emits ESC * for legacy printer compatibility', () async {
    final detail = _buildSampleDetail();
    final service = PrinterService();
    final logoBytes = await File('img/logo-colored.png').readAsBytes();

    final bytes = await service.generateTransactionReceiptBytes(
      detail: detail,
      config: const PrinterConfig(
        name: 'BT58',
        address: '00:11:22:33:44:55',
        paperSize: PrinterPaperSize.mm58,
        imageMode: PrinterImageMode.bitImageColumn,
      ),
      outletName: 'SM Central',
      logoBytes: logoBytes,
      outletSetting: {'show_logo': true},
    );

    expect(_containsSequence(bytes, [0x1B, 0x2A]), isTrue);
  });

  test('EscPosReceiptBuilder wraps long left column cleanly without clipping right column', () {
    final builder = EscPosReceiptBuilder(
      paperSize: PrinterPaperSize.mm58,
      defaultFont: PrinterFontType.fontA,
    );
    builder.columns('Produk Nama Sangat Panjang Sekali Untuk 58mm', 'Rp 120.000');
    final text = latin1.decode(builder.build(), allowInvalid: true);
    expect(text, contains('Rp 120.000'));
    final lines = text.split('\n');
    final priceLine = lines.firstWhere((l) => l.contains('Rp 120.000'));
    expect(priceLine.length, equals(32));
  });

  test('PrinterConfig.fromJson preserves backward compatibility for legacy config without new keys', () {
    final legacyJson = json.encode({
      'name': 'XP-58',
      'address': 'XP-58',
      'connectionType': 'system',
      'paperSize': 'mm58',
      'autoCut': true,
      'openCashDrawer': false,
    });

    final parsed = PrinterConfig.fromJson(legacyJson);
    expect(parsed.feedLines, equals(3));
    expect(parsed.fontType, equals(PrinterFontType.fontA));
    expect(parsed.imageMode, equals(PrinterImageMode.raster));
  });

  test('Test print, shift report, and cash slip honor dynamic feedLines and Font A/B widths', () async {
    final service = PrinterService();
    const config80FontB = PrinterConfig(
      name: 'POS80',
      address: 'POS80',
      connectionType: PrinterConnectionType.system,
      paperSize: PrinterPaperSize.mm80,
      fontType: PrinterFontType.fontB,
      feedLines: 4,
      autoCut: false,
    );

    final testBytes = await service.generateTestReceiptBytes(
      config80FontB,
      outletProfile: {'name': 'Toko Test'},
      outletSetting: {'show_logo': false},
    );
    expect(_containsSequence(testBytes, [0x1B, 0x4D, 0x01]), isTrue);
    expect(_containsSequence(testBytes, [0x1B, 0x64, 0x04]), isTrue);
    final testText = latin1.decode(testBytes, allowInvalid: true);
    final hr80B = testText.split('\n').firstWhere((l) => l.startsWith('---'));
    expect(hr80B.length, equals(64));

    final shiftBytes = await service.generateShiftReportBytes(
      summary: ShiftSummary(
        openingCash: 100000,
        cashSales: 200000,
        nonCashSales: 50000,
        totalSales: 250000,
        cashIn: 0,
        cashOut: 0,
        expectedCash: 300000,
        salesByPaymentMethod: {'Tunai': 200000},
      ),
      config: config80FontB,
    );
    expect(_containsSequence(shiftBytes, [0x1B, 0x64, 0x04]), isTrue);

    final slipBytes = await service.generateCashMovementSlipBytes(
      shiftId: 's-1',
      type: 'cash_in',
      amount: 50000,
      config: config80FontB,
    );
    expect(_containsSequence(slipBytes, [0x1B, 0x64, 0x04]), isTrue);
  });
}
