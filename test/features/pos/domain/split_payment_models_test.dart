import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/features/cart/domain/cart_item.dart';
import 'package:sollu_pos_client/features/pos/domain/split_payment_models.dart';
import 'package:sollu_pos_client/features/pos/presentation/providers/promo_provider.dart';
import 'package:sollu_pos_client/features/shift/data/shift_repository.dart';

class _FakeDioClient implements DioClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

PaymentMethod _method({
  required String id,
  required String name,
  required String type,
  String referencePolicy = 'optional',
  bool openCashDrawer = false,
  bool isSystem = false,
}) {
  return PaymentMethod(
    id: id,
    name: name,
    type: type,
    provider: null,
    accountNumber: null,
    accountName: null,
    referencePolicy: referencePolicy,
    openCashDrawer: openCashDrawer,
    instructions: null,
    qrImageUrl: null,
    isSystem: isSystem,
    isActive: true,
  );
}

void main() {
  group('SplitTenderCalculator', () {
    final cash = _method(
      id: 'pm-cash',
      name: 'Tunai',
      type: 'cash',
      openCashDrawer: true,
      isSystem: true,
    );
    final qris = _method(
      id: 'pm-qris',
      name: 'QRIS',
      type: 'qris',
      openCashDrawer: false,
    );
    final edc = _method(
      id: 'pm-edc',
      name: 'EDC BCA',
      type: 'edc',
      referencePolicy: 'mandatory',
      openCashDrawer: false,
    );

    test('mengizinkan kombinasi Tunai (dengan kembalian) + QRIS', () {
      const grandTotal = 100000.0;
      final qrisRes = SplitTenderCalculator.validateAddTender(
        method: qris,
        amount: 60000,
        reference: 'QR-001',
        grandTotal: grandTotal,
        existingLines: const [],
        maxPayments: 3,
      );
      expect(qrisRes.isValid, isTrue);
      expect(qrisRes.line!.changeAmount, 0.0);

      final lines = [qrisRes.line!];
      expect(SplitTenderCalculator.remainingBalance(grandTotal, lines), 40000);

      // Tunai 50.000 untuk sisa 40.000 -> kembalian 10.000
      final cashRes = SplitTenderCalculator.validateAddTender(
        method: cash,
        amount: 50000,
        reference: null,
        grandTotal: grandTotal,
        existingLines: lines,
        maxPayments: 3,
      );
      expect(cashRes.isValid, isTrue);
      expect(cashRes.line!.changeAmount, 10000);
      expect(cashRes.line!.netAmount, 40000);

      final allLines = [...lines, cashRes.line!];
      expect(SplitTenderCalculator.isFullyPaid(grandTotal, allLines), isTrue);
      expect(SplitTenderCalculator.totalChange(allLines), 10000);
      expect(SplitTenderCalculator.shouldOpenCashDrawer(allLines), isTrue);
    });

    test('menolak non-tunai melebihi sisa tagihan', () {
      final res = SplitTenderCalculator.validateAddTender(
        method: qris,
        amount: 120000,
        reference: null,
        grandTotal: 100000,
        existingLines: const [],
        maxPayments: 3,
      );
      expect(res.isValid, isFalse);
      expect(res.errorMessage, contains('melebihi sisa tagihan'));
    });

    test('menolak duplikasi Tunai, namun mengizinkan non-tunai berulang (2 EDC)', () {
      final cash1 = SplitTenderCalculator.validateAddTender(
        method: cash,
        amount: 20000,
        reference: null,
        grandTotal: 100000,
        existingLines: const [],
        maxPayments: 3,
      );
      expect(cash1.isValid, isTrue);

      final cash2 = SplitTenderCalculator.validateAddTender(
        method: cash,
        amount: 10000,
        reference: null,
        grandTotal: 100000,
        existingLines: [cash1.line!],
        maxPayments: 3,
      );
      expect(cash2.isValid, isFalse);
      expect(cash2.errorMessage, contains('Tunai sudah ditambahkan'));

      final edc1 = SplitTenderCalculator.validateAddTender(
        method: edc,
        amount: 40000,
        reference: 'APPR-1',
        grandTotal: 100000,
        existingLines: [cash1.line!],
        maxPayments: 3,
      );
      expect(edc1.isValid, isTrue);

      final edc2 = SplitTenderCalculator.validateAddTender(
        method: edc,
        amount: 40000,
        reference: 'APPR-2',
        grandTotal: 100000,
        existingLines: [cash1.line!, edc1.line!],
        maxPayments: 3,
      );
      expect(edc2.isValid, isTrue);
    });

    test('mewajibkan nomor referensi jika referencePolicy mandatory', () {
      final res = SplitTenderCalculator.validateAddTender(
        method: edc,
        amount: 50000,
        reference: '   ',
        grandTotal: 100000,
        existingLines: const [],
        maxPayments: 3,
      );
      expect(res.isValid, isFalse);
      expect(res.requiresReferenceFocus, isTrue);
    });

    test('menghormati batas maxPayments outlet', () {
      final line1 = SplitTenderCalculator.validateAddTender(
        method: qris,
        amount: 30000,
        reference: null,
        grandTotal: 100000,
        existingLines: const [],
        maxPayments: 2,
      ).line!;
      final line2 = SplitTenderCalculator.validateAddTender(
        method: qris,
        amount: 30000,
        reference: null,
        grandTotal: 100000,
        existingLines: [line1],
        maxPayments: 2,
      ).line!;
      final line3 = SplitTenderCalculator.validateAddTender(
        method: cash,
        amount: 40000,
        reference: null,
        grandTotal: 100000,
        existingLines: [line1, line2],
        maxPayments: 2,
      );
      expect(line3.isValid, isFalse);
      expect(line3.errorMessage, contains('Maksimal 2 metode'));
    });
  });

  group('SplitBillCalculator', () {
    test('membagi item & diskon nominal tetap secara proporsional tanpa selisih', () {
      final cart = [
        CartItem(
          id: 'item-1',
          productId: 'p1',
          name: 'Kopi Susu',
          price: 25000,
          qty: 2, // 50.000
        ),
        CartItem(
          id: 'item-2',
          productId: 'p2',
          name: 'Croissant',
          price: 50000,
          qty: 1, // 50.000
        ),
      ];
      const discount = AppliedDiscount(
        name: 'Voucher 10rb',
        type: 'fixed',
        value: 10000,
        isManual: true,
      );

      final selection = SplitBillCalculator.buildSelection(
        fullCart: cart,
        selectedQtyByCartItemId: {'item-1': 1}, // 25.000 dari 100.000 (25%)
        cartDiscount: discount,
      );

      expect(selection.totalSelectedQty, 1);
      expect(selection.totalCartQty, 3);
      expect(selection.remainingQty, 2);
      expect(selection.hasRemainingItems, isTrue);
      expect(selection.subDiscount?.value, 2500);
      expect(selection.remainingDiscount?.value, 7500);
      expect(
        (selection.subDiscount!.value + selection.remainingDiscount!.value),
        10000,
      );
    });
  });

  group('ShiftRepository.calculateShiftSummary (Split Payment & Void Guard)', () {
    late AppDatabase db;
    late ShiftRepository shiftRepo;

    setUp(() async {
      db = AppDatabase.forTesting(NativeDatabase.memory());
      shiftRepo = ShiftRepository(_FakeDioClient(), db);

      await db.into(db.paymentMethods).insert(
        PaymentMethodsCompanion.insert(
          id: 'pm-cash',
          name: 'Tunai',
          type: 'cash',
          isSystem: const Value(true),
        ),
      );
      await db.into(db.paymentMethods).insert(
        PaymentMethodsCompanion.insert(
          id: 'pm-qris',
          name: 'QRIS',
          type: 'qris',
        ),
      );
      await db.into(db.paymentMethods).insert(
        PaymentMethodsCompanion.insert(
          id: 'pm-edc',
          name: 'EDC BCA',
          type: 'edc',
        ),
      );
      await db.into(db.shifts).insert(
        ShiftsCompanion.insert(
          id: 'shift-1',
          outletId: 'outlet-1',
          userId: 'user-1',
          shiftNumber: 1,
          openingCash: 200000,
          status: 'open',
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('menghitung uang tutup kasir akurat per metode pembayaran pada transaksi split & mengabaikan void', () async {
      // Transaksi 1 (completed): Total 100.000 = Tunai 60.000 (kembalian 10.000 -> net 50.000) + QRIS 30.000 + EDC 20.000
      await db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          id: 'tx-1',
          outletId: 'outlet-1',
          shiftId: const Value('shift-1'),
          transactionNumber: 'TRX-001',
          subtotal: 100000,
          total: 100000,
          paymentStatus: 'paid',
          status: 'completed',
        ),
      );
      await db.into(db.transactionPayments).insert(
        TransactionPaymentsCompanion.insert(
          id: 'pay-1',
          transactionId: 'tx-1',
          paymentMethodId: const Value('pm-qris'),
          amount: 30000,
          changeAmount: const Value(0),
        ),
      );
      await db.into(db.transactionPayments).insert(
        TransactionPaymentsCompanion.insert(
          id: 'pay-2',
          transactionId: 'tx-1',
          paymentMethodId: const Value('pm-edc'),
          amount: 20000,
          changeAmount: const Value(0),
        ),
      );
      await db.into(db.transactionPayments).insert(
        TransactionPaymentsCompanion.insert(
          id: 'pay-3',
          transactionId: 'tx-1',
          paymentMethodId: const Value('pm-cash'),
          amount: 60000,
          changeAmount: const Value(10000),
        ),
      );

      // Transaksi 2 (void): TIDAK BOLEH ikut dihitung
      await db.into(db.transactions).insert(
        TransactionsCompanion.insert(
          id: 'tx-void',
          outletId: 'outlet-1',
          shiftId: const Value('shift-1'),
          transactionNumber: 'TRX-002',
          subtotal: 75000,
          total: 75000,
          paymentStatus: 'paid',
          status: 'void',
        ),
      );
      await db.into(db.transactionPayments).insert(
        TransactionPaymentsCompanion.insert(
          id: 'pay-void',
          transactionId: 'tx-void',
          paymentMethodId: const Value('pm-cash'),
          amount: 75000,
          changeAmount: const Value(0),
        ),
      );

      final summary = await shiftRepo.calculateShiftSummary('shift-1');

      expect(summary.totalSales, 100000);
      expect(summary.cashSales, 50000);
      expect(summary.nonCashSales, 50000);
      expect(summary.expectedCash, 250000); // 200.000 modal + 50.000 tunai bersih
      expect(summary.salesByPaymentMethod.keys.toList(), ['Tunai', 'QRIS', 'EDC BCA']);
      expect(summary.salesByPaymentMethod['Tunai'], 50000);
      expect(summary.salesByPaymentMethod['QRIS'], 30000);
      expect(summary.salesByPaymentMethod['EDC BCA'], 20000);
    });
  });
}
