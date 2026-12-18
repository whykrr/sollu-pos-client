import 'dart:convert';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/enums/pos_shift_mode.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/core/utils/supervisor_auth_proof_helper.dart';
import 'package:sollu_pos_client/features/auth/presentation/providers/pos_idle_lock_provider.dart';
import 'package:sollu_pos_client/features/pos/data/transaction_repository.dart';
import 'package:sollu_pos_client/features/pos/presentation/utils/payment_method_ux_helper.dart';
import 'package:sollu_pos_client/features/settings/presentation/providers/outlet_settings_provider.dart';
import 'package:sollu_pos_client/features/shift/data/shift_repository.dart';
import 'package:sollu_pos_client/features/shift/presentation/providers/shift_provider.dart';
import 'package:sollu_pos_client/features/shift/presentation/widgets/dedicated_shift_lock_overlay.dart';

void main() {
  setUpAll(() {
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://api.sollu.test');
  });

  group('Payment UX Helper (Preventive Guards)', () {
    final cash = PaymentMethod(
      id: 'pm-cash',
      name: 'Tunai',
      type: 'cash',
      referencePolicy: 'hidden',
      openCashDrawer: true,
      isSystem: true,
      isActive: true,
    );
    final qris = PaymentMethod(
      id: 'pm-qris',
      name: 'QRIS',
      type: 'qris',
      referencePolicy: 'optional',
      openCashDrawer: false,
      isSystem: false,
      isActive: true,
    );

    test('returns distinct colors and explicit labels per method', () {
      expect(
        PaymentMethodUxHelper.colorForMethod(cash),
        isNot(equals(PaymentMethodUxHelper.colorForMethod(qris))),
      );
      expect(
        PaymentMethodUxHelper.ctaLabel(
          method: null,
          amount: 50000,
          awaitingNonCashConfirm: false,
        ),
        'Pilih Metode Pembayaran',
      );
      expect(
        PaymentMethodUxHelper.ctaLabel(
          method: cash,
          amount: 50000,
          awaitingNonCashConfirm: false,
        ),
        contains('TUNAI'),
      );
      expect(
        PaymentMethodUxHelper.ctaLabel(
          method: qris,
          amount: 50000,
          awaitingNonCashConfirm: false,
        ),
        contains('QRIS'),
      );
      expect(
        PaymentMethodUxHelper.ctaLabel(
          method: qris,
          amount: 50000,
          awaitingNonCashConfirm: true,
        ),
        contains('Diterima'),
      );
    });
  });

  group('Payment Correction & Shift Reconciliation', () {
    test('updating Cash to QRIS updates expectedCash and enqueues HMAC proof without plaintext PIN', () async {
      final db = AppDatabase.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      final dio = DioClient(SecureStorageService());
      final shiftRepo = ShiftRepository(dio, db);
      final txRepo = TransactionRepository(db, dio, null, shiftRepo);

      await db.into(db.paymentMethods).insert(
            PaymentMethodsCompanion.insert(
              id: 'pm-cash',
              name: 'Tunai',
              type: 'cash',
              referencePolicy: const Value('hidden'),
            ),
          );
      await db.into(db.paymentMethods).insert(
            PaymentMethodsCompanion.insert(
              id: 'pm-qris',
              name: 'QRIS',
              type: 'qris',
              referencePolicy: const Value('optional'),
            ),
          );
      await db.into(db.shifts).insert(
            ShiftsCompanion.insert(
              id: 'shift-open',
              outletId: 'outlet-1',
              userId: 'cashier-a',
              shiftNumber: 1,
              openingCash: 100000,
              status: 'open',
            ),
          );
      await db.into(db.transactions).insert(
            TransactionsCompanion.insert(
              id: 'tx-1',
              outletId: 'outlet-1',
              shiftId: const Value('shift-open'),
              cashierId: const Value('cashier-a'),
              cashierName: const Value('Kasir A'),
              transactionNumber: 'TRX-001',
              subtotal: 60000,
              total: 60000,
              paymentStatus: 'paid',
              status: 'completed',
            ),
          );
      await db.into(db.transactionPayments).insert(
            TransactionPaymentsCompanion.insert(
              id: 'pay-old',
              transactionId: 'tx-1',
              paymentMethodId: const Value('pm-cash'),
              amount: 60000,
            ),
          );

      final before = await shiftRepo.calculateShiftSummary('shift-open');
      expect(before.expectedCash, 160000.0);
      expect(before.cashSales, 60000.0);
      expect(before.nonCashSales, 0.0);

      final proof = SupervisorAuthProofHelper.create(
        hardwareSignature: 'hw-secret',
        outletDeviceId: 'dev-1',
        action: 'transaction.payment_update',
        entityId: 'tx-1',
        supervisorId: 'spv-1',
        supervisorName: 'Supervisor',
      );

      final res = await txRepo.updateTransactionPayments(
        transactionId: 'tx-1',
        payments: const [
          (
            paymentMethodId: 'pm-qris',
            amount: 60000.0,
            changeAmount: 0.0,
            paymentReference: 'QR-999',
          ),
        ],
        reason: 'Salah klik Tunai padahal QRIS',
        actorUserId: 'cashier-a',
        supervisorProof: proof,
      );

      expect(res.success, isTrue);

      final after = await shiftRepo.calculateShiftSummary('shift-open');
      expect(after.expectedCash, 100000.0);
      expect(after.cashSales, 0.0);
      expect(after.nonCashSales, 60000.0);

      final outboxRows = await db.select(db.syncOutbox).get();
      expect(outboxRows, hasLength(1));
      expect(outboxRows.first.operationType, 'transaction.payment_update');
      final decoded = jsonDecode(outboxRows.first.payloadJson) as Map<String, dynamic>;
      expect(decoded['supervisor_id'], 'spv-1');
      expect(decoded['supervisor_auth_proof'], proof.authProof);
      expect(decoded.containsKey('supervisor_pin'), isFalse);
    });
  });

  group('DedicatedShiftLockOverlay', () {
    testWidgets('renders lock banner with opener name and force close button', (tester) async {
      final activeShift = Shift(
        id: 'shift-a',
        outletId: 'outlet-1',
        userId: 'user-a',
        shiftNumber: 7,
        openingCash: 100000,
        openingDiscrepancy: 0,
        retainedCash: 0,
        depositedCash: 0,
        status: 'open',
        openedAt: DateTime(2026, 12, 19, 8, 0),
        isOffline: true,
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            cashierNameProvider('user-a').overrideWith((_) async => 'Kasir A'),
          ],
          child: MaterialApp(
            home: DedicatedShiftLockOverlay(
              activeShift: activeShift,
              activeEmployeeName: 'Kasir B',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mode Dedicated Shift Aktif'), findsOneWidget);
      expect(find.textContaining('Kasir A'), findsWidgets);
      expect(find.textContaining('Kasir B'), findsOneWidget);
      expect(find.text('Tutup Paksa Shift (PIN Supervisor)'), findsOneWidget);
    });
  });

  group('PosLockNotifier', () {
    test('initializes cleanly without reading uninitialized state for all policies', () {
      for (final policy in PosIdleLockPolicy.values) {
        final container = ProviderContainer(
          overrides: [
            idleLockPolicyProvider.overrideWithValue(policy),
            idleLockTimeoutMinutesProvider.overrideWithValue(5),
          ],
        );
        addTearDown(container.dispose);

        expect(container.read(posLockProvider).isLocked, isFalse);

        container.read(posLockProvider.notifier).registerActivity();
        expect(container.read(posLockProvider).isLocked, isFalse);

        container.read(posLockProvider.notifier).lock(reason: 'Manual');
        expect(container.read(posLockProvider).isLocked, isTrue);

        container.read(posLockProvider.notifier).unlock();
        expect(container.read(posLockProvider).isLocked, isFalse);

        container.read(posLockProvider.notifier).lockAfterTransactionIfNeeded();
        expect(
          container.read(posLockProvider).isLocked,
          policy == PosIdleLockPolicy.afterTransaction,
        );
      }
    });
  });
}
