import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../../core/database/app_database.dart';
import '../../../core/enums/transaction_enums.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/dio_client.dart';
import '../../../core/services/outlet_settings_service.dart';
import '../../../core/sync/data/sync_outbox_dao.dart';
import '../../../core/sync/models/sync_models.dart';
import '../../../core/utils/supervisor_auth_proof_helper.dart';
import '../../shift/data/shift_repository.dart';
import '../presentation/providers/cart_provider.dart';

enum SyncOutcome {
  success,
  networkOffline,
  serverError,
}

class SyncResult {
  final SyncOutcome outcome;
  final String? errorMessage;
  final int? statusCode;

  const SyncResult.success()
      : outcome = SyncOutcome.success,
        errorMessage = null,
        statusCode = 200;

  const SyncResult.networkOffline([this.errorMessage])
      : outcome = SyncOutcome.networkOffline,
        statusCode = null;

  const SyncResult.serverError(this.statusCode, this.errorMessage)
      : outcome = SyncOutcome.serverError;
}

class TransactionDetailData {
  final Transaction transaction;
  final List<TransactionItem> items;
  final Map<String, List<TransactionItemModifier>> modifiersByItemId;
  final List<TransactionPayment> payments;
  final TransactionPromo? promo;
  final PaymentMethod? paymentMethod;
  final List<PaymentMethod> paymentMethods;
  final Customer? customer;

  TransactionDetailData({
    required this.transaction,
    required this.items,
    required this.modifiersByItemId,
    required this.payments,
    this.promo,
    this.paymentMethod,
    this.paymentMethods = const [],
    this.customer,
  });
}

class TransactionPaymentMethodInfo {
  final String? paymentMethodId;
  final String name;
  final String? type;

  const TransactionPaymentMethodInfo({
    this.paymentMethodId,
    required this.name,
    this.type,
  });
}

String resolveTransactionPaymentLabel(
  Transaction tx,
  List<TransactionPaymentMethodInfo>? methods,
) {
  if (methods != null && methods.isNotEmpty) {
    final seen = <String>{};
    final names = <String>[];
    for (final m in methods) {
      final trimmed = m.name.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        names.add(trimmed);
      }
    }
    if (names.isNotEmpty) return names.join(' + ');
  }
  if (tx.paymentStatus.trim().toLowerCase() == 'paid') {
    return 'Tunai';
  }
  return '-';
}

class RemoteTransactionFetchResult {
  final bool success;
  final int fetchedCount;
  final int totalRemote;
  final int currentPage;
  final bool hasMore;
  final String? errorMessage;

  const RemoteTransactionFetchResult({
    required this.success,
    this.fetchedCount = 0,
    this.totalRemote = 0,
    this.currentPage = 1,
    this.hasMore = false,
    this.errorMessage,
  });
}

class TransactionRepository {
  final AppDatabase _database;
  // ignore: unused_field
  final DioClient _dioClient;
  final OutletSettingsService? _outletSettingsService;
  // ignore: unused_field
  final ShiftRepository? _shiftRepository;
  final SyncOutboxDao _outboxDao;
  final void Function(SyncTrigger)? _onOutboxEnqueued;
  final Uuid _uuid = const Uuid();

  TransactionRepository(
    this._database,
    this._dioClient, [
    this._outletSettingsService,
    this._shiftRepository,
    SyncOutboxDao? outboxDao,
    this._onOutboxEnqueued,
  ]) : _outboxDao = outboxDao ?? SyncOutboxDao(_database);

  /// Helper untuk mendapatkan inisial outlet
  String resolveOutletInitial(String outletName) {
    final clean = outletName.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (clean.isEmpty) return 'POS';
    final words = clean.split(' ');
    if (words.length >= 2) {
      return words.map((w) => w.isNotEmpty ? w[0].toUpperCase() : '').join();
    }
    return clean.length >= 3
        ? clean.substring(0, 3).toUpperCase()
        : clean.toUpperCase().padRight(3, 'X');
  }

  /// Menghasilkan nomor transaksi unik TRX/YYYY.MM.DD/{Inisial Outlet}.POS/XXXX
  Future<String> generateTransactionNumber({String? outletName}) async {
    final now = DateTime.now();
    final dateStr = DateFormat('yyyy.MM.dd').format(now);

    String outletInit = 'POS';
    if (_outletSettingsService != null) {
      final profile = _outletSettingsService.getOutletProfile();
      if (profile != null && profile['initial'] != null && profile['initial'].toString().isNotEmpty) {
        outletInit = profile['initial'].toString().toUpperCase();
      } else if (profile != null && profile['name'] != null) {
        outletInit = resolveOutletInitial(profile['name'].toString());
      } else if (outletName != null) {
        outletInit = resolveOutletInitial(outletName);
      }
    } else if (outletName != null) {
      outletInit = resolveOutletInitial(outletName);
    }

    final channelInit = 'POS';
    final prefix = 'TRX/$dateStr/$outletInit.$channelInit/';

    final countRows = await (_database.select(
      _database.transactions,
    )..where((t) => t.transactionNumber.like('$prefix%'))).get();

    final nextNumber = countRows.length + 1;
    return '$prefix${nextNumber.toString().padLeft(4, '0')}';
  }

  /// Membuat transaksi lengkap secara offline-first dan potong stok
  Future<({Transaction transaction, TransactionDetailData detail})>
  createTransaction({
    String? shiftId,
    String? cashierId,
    String? cashierName,
    String? customerId,
    required List<CartItem> items,
    required double subtotal,
    required double discountAmount,
    String? discountType,
    double? discountValue,
    String? promoName,
    String? promoId,
    required double taxAmount,
    double serviceChargeAmount = 0.0,
    required double total,
    PaymentMethod? paymentMethod,
    double? cashReceived,
    double? changeAmount,
    String? paymentReference,
    List<({
      String? paymentMethodId,
      double amount,
      double changeAmount,
      String? paymentReference,
    })>? multiPayments,
    String? notes,
    String outletId = 'default-outlet',
    String type = 'walk_in',
  }) async {
    // Database Guard: Cegah transaksi tanpa shift jika Shift Kasir aktif
    String? resolvedShiftId = shiftId;
    if (resolvedShiftId == null && _shiftRepository != null) {
      final activeShift = await _shiftRepository.getActiveShift();
      resolvedShiftId = activeShift?.id;
    }

    if (resolvedShiftId == null && (_outletSettingsService?.hasFeature('shift_cashier') == true)) {
      throw StateError('Transaksi ditolak: Shift kasir wajib dibuka sebelum melakukan transaksi.');
    }

    final txId = _uuid.v4();
    final txNumber = await generateTransactionNumber();
    final now = DateTime.now();
    String? resolvedCashierName = cashierName?.trim().isNotEmpty == true
        ? cashierName!.trim()
        : null;
    if (resolvedCashierName == null &&
        cashierId != null &&
        cashierId.isNotEmpty) {
      final emp = await (_database.select(_database.employees)
            ..where((e) => e.id.equals(cashierId))
            ..limit(1))
          .getSingleOrNull();
      resolvedCashierName = emp?.name;
    }

    final result = await _database.transaction(() async {
      // 1. Simpan Transaksi Utama
      await _database
          .into(_database.transactions)
          .insert(
            TransactionsCompanion.insert(
              id: txId,
              outletId: outletId,
              shiftId: Value(resolvedShiftId),
              customerId: Value(customerId),
              cashierId: Value(cashierId),
              cashierName: Value(resolvedCashierName),
              channel: const Value('pos'),
              type: Value(type),
              transactionNumber: txNumber,
              subtotal: subtotal,
              discountAmount: Value(discountAmount),
              discountType: Value(discountType),
              discountValue: Value(discountValue),
              promoName: Value(promoName),
              taxAmount: Value(taxAmount),
              serviceChargeAmount: Value(serviceChargeAmount),
              shippingFee: const Value(0.0),
              total: total,
              paymentStatus: TransactionPaymentStatus.paid.value,
              status: TransactionStatus.completed.value,
              notes: Value(notes),
              isOffline: const Value(true),
              offlineId: Value(txId),
              syncStatus: const Value('pending'),
              syncAttempts: const Value(0),
              createdAt: Value(now),
            ),
          );

      // 2. Simpan Item Transaksi & Catat Local Stock Reservation (Anti-Drift)
      final List<TransactionItem> createdItems = [];
      final Map<String, List<TransactionItemModifier>>
      createdModifiersByItemId = {};
      final List<StockReservationInput> stockReservations = [];

      for (final cartItem in items) {
        final itemId = _uuid.v4();

        String? resolvedProductId = cartItem.productId.isNotEmpty
            ? cartItem.productId
            : null;
        String? resolvedProductItemId = (cartItem.productItemId != null &&
                cartItem.productItemId!.isNotEmpty)
            ? cartItem.productItemId
            : null;
        String? resolvedInventoryItemId = cartItem.inventoryItemId.isNotEmpty
            ? cartItem.inventoryItemId
            : null;
        String? resolvedVariantGroupOptionId = cartItem.variantGroupOptionId;

        // Jika variantGroupOptionId belum terpasang langsung tapi ada selectedVariants
        if (resolvedVariantGroupOptionId == null &&
            cartItem.selectedVariants.isNotEmpty) {
          resolvedVariantGroupOptionId =
              cartItem.selectedVariants.values.firstOrNull;
        }

        // Resolusi productItemId jika belum ada di cartItem
        if (resolvedProductItemId == null && resolvedProductId != null) {
          final variantOptionIds = cartItem.selectedVariants.values.toList();
          if (resolvedVariantGroupOptionId != null &&
              !variantOptionIds.contains(resolvedVariantGroupOptionId)) {
            variantOptionIds.add(resolvedVariantGroupOptionId);
          }
          if (variantOptionIds.isNotEmpty) {
            final inClause =
                List.filled(variantOptionIds.length, '?').join(',');
            final row = await _database.customSelect(
              '''
              SELECT piv.product_item_id
              FROM product_item_variant_group_options piv
              INNER JOIN product_items pi ON pi.id = piv.product_item_id
              WHERE pi.product_id = ? AND piv.variant_group_option_id IN ($inClause)
              GROUP BY piv.product_item_id
              HAVING COUNT(DISTINCT piv.variant_group_option_id) = ?
                AND (SELECT COUNT(*) FROM product_item_variant_group_options WHERE product_item_id = piv.product_item_id) = ?
              LIMIT 1
              ''',
              variables: [
                Variable.withString(resolvedProductId),
                ...variantOptionIds.map((id) => Variable.withString(id)),
                Variable.withInt(variantOptionIds.length),
                Variable.withInt(variantOptionIds.length),
              ],
            ).getSingleOrNull();
            resolvedProductItemId = row?.read<String>('product_item_id');
          }

          if (resolvedProductItemId == null) {
            final pi = await (_database.select(_database.productItems)
                  ..where((p) => p.productId.equals(resolvedProductId))
                  ..limit(1))
                .getSingleOrNull();
            resolvedProductItemId = pi?.id;
          }
        }

        // Jika inventoryItemId belum ada dan trackInventory aktif, cari dari database
        if (resolvedInventoryItemId == null &&
            resolvedProductItemId != null &&
            cartItem.trackInventory) {
          final inv = await (_database.select(_database.inventories)
                ..where((i) => i.productItemId.equals(resolvedProductItemId!))
                ..limit(1))
              .getSingleOrNull();
          resolvedInventoryItemId = inv?.id;
        }

        if (cartItem.trackInventory &&
            resolvedInventoryItemId == null &&
            resolvedProductId != null) {
          if (resolvedVariantGroupOptionId != null) {
            final row = await _database
                .customSelect(
                  '''
              SELECT i.id FROM inventories i
              INNER JOIN inventory_item_variant_group_options piv ON piv.inventory_item_id = i.id
              WHERE i.product_id = ? AND piv.variant_group_option_id = ?
              LIMIT 1
              ''',
                  variables: [
                    Variable.withString(resolvedProductId),
                    Variable.withString(resolvedVariantGroupOptionId),
                  ],
                )
                .getSingleOrNull();

            if (row != null) {
              resolvedInventoryItemId = row.read<String>('id');
            }
          }

          if (resolvedInventoryItemId == null) {
            final inv = await (_database.select(_database.inventories)
                  ..where((i) => i.productId.equals(resolvedProductId))
                  ..limit(1))
                .getSingleOrNull();
            if (inv != null) {
              resolvedInventoryItemId = inv.id;
            }
          }
        }

        if (resolvedVariantGroupOptionId == null &&
            resolvedInventoryItemId != null) {
          final piv = await (_database.select(
                _database.inventoryItemVariantGroupOptions,
              )
                ..where((p) => p.inventoryItemId.equals(resolvedInventoryItemId!))
                ..limit(1))
              .getSingleOrNull();
          if (piv != null) {
            resolvedVariantGroupOptionId = piv.variantGroupOptionId;
          }
        }

        // Hitung nilai diskon
        double itemDiscountAmount = 0.0;
        String? itemDiscountType = cartItem.discountType;
        double? itemDiscountValue = cartItem.discountValue;

        if (itemDiscountType == 'percentage') {
          itemDiscountAmount =
              (cartItem.price * (itemDiscountValue ?? 0) / 100) * cartItem.qty;
        } else if (itemDiscountType == 'fixed') {
          itemDiscountAmount = (itemDiscountValue ?? 0) * cartItem.qty;
        }

        final itemSubtotal =
            (cartItem.price * cartItem.qty) - itemDiscountAmount;

        await _database
            .into(_database.transactionItems)
            .insert(
              TransactionItemsCompanion.insert(
                id: itemId,
                transactionId: txId,
                productId: Value(resolvedProductId),
                productItemId: Value(resolvedProductItemId),
                inventoryItemId: Value(resolvedInventoryItemId),
                variantGroupOptionId: Value(resolvedVariantGroupOptionId),
                productName: cartItem.name,
                price: cartItem.price,
                qty: cartItem.qty.toDouble(),
                discountType: Value(itemDiscountType),
                discountValue: Value(itemDiscountValue),
                discountAmount: Value(itemDiscountAmount),
                subtotal: itemSubtotal,
                notes: Value(cartItem.notes),
                metadata: Value(cartItem.metadata.isNotEmpty ? jsonEncode(cartItem.metadata) : null),
                createdAt: Value(now),
              ),
            );

        createdItems.add(
          TransactionItem(
            id: itemId,
            transactionId: txId,
            productId: resolvedProductId,
            productItemId: resolvedProductItemId,
            inventoryItemId: resolvedInventoryItemId,
            variantGroupOptionId: resolvedVariantGroupOptionId,
            productName: cartItem.name,
            price: cartItem.price,
            qty: cartItem.qty.toDouble(),
            discountType: itemDiscountType,
            discountValue: itemDiscountValue,
            discountAmount: itemDiscountAmount,
            subtotal: itemSubtotal,
            notes: cartItem.notes,
            metadata: cartItem.metadata.isNotEmpty ? jsonEncode(cartItem.metadata) : null,
            createdAt: now,
          ),
        );

        // Catat reservasi stok lokal (negatif) tanpa memutasi inventories.stock (server_stock)
        if (cartItem.trackInventory && resolvedInventoryItemId != null) {
          final inventory =
              await (_database.select(_database.inventories)
                    ..where((i) => i.id.equals(resolvedInventoryItemId!))
                    ..limit(1))
                  .getSingleOrNull();

          if (inventory != null && inventory.trackInventory) {
            stockReservations.add(
              StockReservationInput(
                inventoryItemId: resolvedInventoryItemId,
                deltaQty: -cartItem.qty.toDouble(),
              ),
            );
          }
        }

        final List<TransactionItemModifier> itemMods = [];
        if (cartItem.selectedModifiers.isNotEmpty) {
          for (final entry in cartItem.selectedModifiers.entries) {
            for (final modOptionIdOrName in entry.value) {
              final modId = _uuid.v4();
              final modOption =
                  await (_database.select(_database.modifierOptions)
                        ..where((m) => m.id.equals(modOptionIdOrName)))
                      .getSingleOrNull();

              final modName = modOption?.name ?? modOptionIdOrName;
              final modPrice = modOption?.price ?? 0.0;
              final modOptionId =
                  modOption?.id ??
                  (modOptionIdOrName.contains('-') ? modOptionIdOrName : null);

              await _database
                  .into(_database.transactionItemModifiers)
                  .insert(
                    TransactionItemModifiersCompanion.insert(
                      id: modId,
                      transactionItemId: itemId,
                      modifierOptionId: Value(modOptionId),
                      modifierName: modName,
                      price: Value(modPrice),
                      qty: const Value(1.0),
                    ),
                  );

              itemMods.add(
                TransactionItemModifier(
                  id: modId,
                  transactionItemId: itemId,
                  modifierOptionId: modOptionId,
                  modifierName: modName,
                  price: modPrice,
                  qty: 1.0,
                ),
              );
            }
          }
        }
        createdModifiersByItemId[itemId] = itemMods;
      }

      // 3. Simpan Pembayaran Transaksi (Multi-Tender Support)
      final List<TransactionPayment> createdPayments = [];

      if (multiPayments != null && multiPayments.isNotEmpty) {
        for (final p in multiPayments) {
          final paymentId = _uuid.v4();
          await _database.into(_database.transactionPayments).insert(
                TransactionPaymentsCompanion.insert(
                  id: paymentId,
                  transactionId: txId,
                  paymentMethodId: Value(p.paymentMethodId),
                  amount: p.amount,
                  changeAmount: Value(p.changeAmount),
                  paymentReference: Value(p.paymentReference),
                  paidAt: Value(now),
                ),
              );
          createdPayments.add(
            TransactionPayment(
              id: paymentId,
              transactionId: txId,
              paymentMethodId: p.paymentMethodId,
              amount: p.amount,
              changeAmount: p.changeAmount,
              paymentReference: p.paymentReference,
              paidAt: now,
            ),
          );
        }
      } else if (paymentMethod != null) {
        final paymentId = _uuid.v4();
        final paymentAmount = paymentMethod.type == 'cash'
            ? (cashReceived ?? total)
            : total;
        final resolvedChange = changeAmount ?? 0.0;

        final trimmedRef = paymentReference?.trim();
        final resolvedRef = (trimmedRef != null && trimmedRef.isNotEmpty)
            ? trimmedRef
            : null;

        await _database.into(_database.transactionPayments).insert(
              TransactionPaymentsCompanion.insert(
                id: paymentId,
                transactionId: txId,
                paymentMethodId: Value(paymentMethod.id),
                amount: paymentAmount,
                changeAmount: Value(resolvedChange),
                paymentReference: Value(resolvedRef),
                paidAt: Value(now),
              ),
            );

        createdPayments.add(
          TransactionPayment(
            id: paymentId,
            transactionId: txId,
            paymentMethodId: paymentMethod.id,
            amount: paymentAmount,
            changeAmount: resolvedChange,
            paymentReference: resolvedRef,
            paidAt: now,
          ),
        );
      }

      // 4. Simpan Promo Transaksi jika ada
      TransactionPromo? createdPromo;
      if (promoName != null && promoName.isNotEmpty) {
        final txPromoId = _uuid.v4();
        await _database
            .into(_database.transactionPromos)
            .insert(
              TransactionPromosCompanion.insert(
                id: txPromoId,
                transactionId: txId,
                promoId: Value(promoId),
                promoName: promoName,
                discountType: discountType ?? 'fixed',
                discountValue: Value(discountValue ?? discountAmount),
                discountAmount: Value(discountAmount),
                createdAt: Value(now),
              ),
            );

        createdPromo = TransactionPromo(
          id: txPromoId,
          transactionId: txId,
          promoId: promoId,
          promoName: promoName,
          discountType: discountType ?? 'fixed',
          discountValue: discountValue ?? discountAmount,
          discountAmount: discountAmount,
          createdAt: now,
        );
      }

      // Ambil objek transaksi yang tersimpan
      final createdTx = await (_database.select(
        _database.transactions,
      )..where((t) => t.id.equals(txId))).getSingle();

      Customer? resolvedCustomer;
      if (customerId != null) {
        resolvedCustomer = await (_database.select(
          _database.customers,
        )..where((c) => c.id.equals(customerId))).getSingleOrNull();
      }

      // 5. Enqueue ke Unified Sync Outbox + Local Stock Reservations secara atomik
      final itemsPayload = createdItems.map((it) {
        final mods = createdModifiersByItemId[it.id] ?? const [];
        return {
          'product_id': it.productId,
          'product_item_id': it.productItemId,
          'inventory_item_id': it.inventoryItemId,
          'product_name': it.productName,
          'price': it.price,
          'qty': it.qty,
          'discount_amount': it.discountAmount,
          'subtotal': it.subtotal,
          'promo_name': it.promoName,
          'notes': it.notes,
          'metadata': it.metadata != null ? jsonDecode(it.metadata!) : null,
          'modifiers': mods
              .map(
                (m) => {
                  'modifier_option_id': m.modifierOptionId,
                  'modifier_name': m.modifierName,
                  'price': m.price,
                  'qty': m.qty,
                },
              )
              .toList(),
        };
      }).toList();

      await _outboxDao.enqueueOperation(
        idempotencyKey: 'tx-create-$txId',
        operationType: 'transaction.create',
        entityId: txId,
        occurredAt: now,
        payload: {
          'offline_id': txId,
          'shift_id': resolvedShiftId,
          'customer_id': customerId,
          'cashier_id': cashierId,
          'channel': createdTx.channel,
          'type': createdTx.type,
          'transaction_number': createdTx.transactionNumber,
          'subtotal': createdTx.subtotal,
          'discount_amount': createdTx.discountAmount,
          'discount_type': createdTx.discountType,
          'discount_value': createdTx.discountValue,
          'promo_name': createdTx.promoName,
          'tax_amount': createdTx.taxAmount,
          'service_charge_amount': createdTx.serviceChargeAmount,
          'shipping_fee': createdTx.shippingFee,
          'total': createdTx.total,
          'payment_status': createdTx.paymentStatus,
          'status': createdTx.status,
          'notes': createdTx.notes,
          'items': itemsPayload,
          'payments': createdPayments
              .map(
                (p) => {
                  'payment_method_id': p.paymentMethodId,
                  'amount': p.amount,
                  'change_amount': p.changeAmount,
                  'payment_reference': p.paymentReference,
                  'paid_at': p.paidAt.toIso8601String(),
                },
              )
              .toList(),
          'promos': createdPromo != null
              ? [
                  {
                    'promo_id': createdPromo.promoId,
                    'promo_name': createdPromo.promoName,
                    'discount_type': createdPromo.discountType,
                    'discount_value': createdPromo.discountValue,
                    'discount_amount': createdPromo.discountAmount,
                  },
                ]
              : [],
        },
        stockReservations: stockReservations,
      );

      final resolvedPaymentMethods = <PaymentMethod>[];
      final uniqueMethodIds = createdPayments
          .map((p) => p.paymentMethodId)
          .whereType<String>()
          .toSet();
      if (uniqueMethodIds.isNotEmpty) {
        final methods = await (_database.select(_database.paymentMethods)
              ..where((m) => m.id.isIn(uniqueMethodIds.toList())))
            .get();
        resolvedPaymentMethods.addAll(methods);
      } else if (paymentMethod != null) {
        resolvedPaymentMethods.add(paymentMethod);
      }

      final detailData = TransactionDetailData(
        transaction: createdTx,
        items: createdItems,
        modifiersByItemId: createdModifiersByItemId,
        payments: createdPayments,
        promo: createdPromo,
        paymentMethod: paymentMethod ?? resolvedPaymentMethods.firstOrNull,
        paymentMethods: resolvedPaymentMethods,
        customer: resolvedCustomer,
      );

      return (transaction: createdTx, detail: detailData);
    });

    // 6. Trigger SyncEngine V2 secara non-blocking
    _onOutboxEnqueued?.call(SyncTrigger.checkout);

    return result;
  }

  /// Mendapatkan jumlah transaksi yang belum tersinkron
  Future<String?> getLastTransactionId() async {
    final tx =
        await (_database.select(_database.transactions)
              ..orderBy([
                (t) => OrderingTerm(
                  expression: t.createdAt,
                  mode: OrderingMode.desc,
                ),
              ])
              ..limit(1))
            .getSingleOrNull();
    return tx?.id;
  }

  Future<int> getUnsyncedTransactionsCount() async {
    final countRows = await (_database.select(
      _database.transactions,
    )..where((t) => t.isOffline.equals(true))).get();
    return countRows.length;
  }

  /// Mendapatkan daftar transaksi yang belum tersinkron
  Future<List<Transaction>> getUnsyncedTransactions() async {
    return await (_database.select(
      _database.transactions,
    )..where((t) => t.isOffline.equals(true))).get();
  }

  /// Mendapatkan daftar transaksi yang gagal sinkron (Dead-Letter Queue)
  Future<List<Transaction>> getFailedTransactions() async {
    return await (_database.select(
      _database.transactions,
    )..where((t) => t.isOffline.equals(true) & t.syncStatus.equals('failed'))).get();
  }

  /// Memantau jumlah transaksi yang gagal sinkron secara realtime
  Stream<int> watchFailedTransactionsCount() {
    return (_database.select(_database.transactions)
          ..where((t) => t.isOffline.equals(true) & t.syncStatus.equals('failed')))
        .watch()
        .map((rows) => rows.length);
  }

  /// Memantau jumlah transaksi yang belum tersinkron (pending / syncing) secara realtime
  Stream<int> watchUnsyncedTransactionsCount() {
    return (_database.select(_database.transactions)
          ..where((t) => t.isOffline.equals(true) & t.syncStatus.isNotValue('synced')))
        .watch()
        .map((rows) => rows.length);
  }

  /// Memantau transaksi pada shift yang sedang aktif
  Stream<List<Transaction>> watchCurrentShiftTransactions(String shiftId) {
    return (_database.select(_database.transactions)
          ..where((t) => t.shiftId.equals(shiftId))
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  /// Memantau seluruh transaksi lokal (untuk layar Riwayat Transaksi)
  Stream<List<Transaction>> watchAllTransactions({
    String? searchQuery,
    DateTime? date,
    String? channel,
    String? syncStatus,
    String? paymentMethodId,
  }) {
    return (_database.select(_database.transactions)
          ..where((t) {
            Expression<bool> predicate = const Constant(true);
            if (searchQuery != null && searchQuery.isNotEmpty) {
              predicate =
                  predicate &
                  (t.transactionNumber.like('%$searchQuery%') |
                      t.promoName.like('%$searchQuery%') |
                      t.notes.like('%$searchQuery%'));
            }
            if (date != null) {
              final startOfDay = DateTime(date.year, date.month, date.day);
              final endOfDay = DateTime(
                date.year,
                date.month,
                date.day,
                23,
                59,
                59,
              );
              predicate =
                  predicate &
                  t.createdAt.isBiggerOrEqualValue(startOfDay) &
                  t.createdAt.isSmallerOrEqualValue(endOfDay);
            }
            if (channel != null && channel.isNotEmpty) {
              predicate = predicate & t.channel.equals(channel);
            }
            if (syncStatus != null && syncStatus.isNotEmpty) {
              if (syncStatus == 'synced') {
                predicate = predicate & t.isOffline.equals(false);
              } else if (syncStatus == 'failed') {
                predicate = predicate & t.syncStatus.equals('failed');
              } else if (syncStatus == 'pending') {
                predicate = predicate & t.isOffline.equals(true) & t.syncStatus.isNotValue('failed');
              } else if (syncStatus == 'unsynced') {
                predicate = predicate & t.isOffline.equals(true);
              }
            }
            if (paymentMethodId != null && paymentMethodId.isNotEmpty) {
              final subQuery = _database.selectOnly(_database.transactionPayments)
                ..addColumns([_database.transactionPayments.id])
                ..where(
                  _database.transactionPayments.transactionId.equalsExp(t.id) &
                      _database.transactionPayments.paymentMethodId.equals(
                        paymentMethodId,
                      ),
                );
              predicate = predicate & existsQuery(subQuery);
            }
            return predicate;
          })
          ..orderBy([
            (t) =>
                OrderingTerm(expression: t.createdAt, mode: OrderingMode.desc),
          ]))
        .watch();
  }

  /// Memantau daftar metode pembayaran per transaksi (untuk tabel & dialog riwayat).
  Stream<Map<String, List<TransactionPaymentMethodInfo>>>
      watchTransactionPaymentMethods() {
    final p = _database.transactionPayments;
    final m = _database.paymentMethods;

    return _database
        .customSelect(
          '''
      SELECT
        p.transaction_id AS transaction_id,
        p.payment_method_id AS payment_method_id,
        COALESCE(m.name, 'Tunai') AS method_name,
        m.type AS method_type
      FROM transaction_payments p
      LEFT JOIN payment_methods m ON m.id = p.payment_method_id
      ORDER BY p.paid_at ASC, p.id ASC
      ''',
          readsFrom: {p, m},
        )
        .watch()
        .map((rows) {
          final result = <String, List<TransactionPaymentMethodInfo>>{};
          for (final row in rows) {
            final txId = row.read<String>('transaction_id');
            final pmId = row.readNullable<String>('payment_method_id');
            final name = row.read<String>('method_name');
            final type = row.readNullable<String>('method_type');
            result.putIfAbsent(txId, () => []).add(
                  TransactionPaymentMethodInfo(
                    paymentMethodId: pmId,
                    name: name,
                    type: type,
                  ),
                );
          }
          return result;
        });
  }

  /// Memantau ringkasan metode pembayaran (parameterized, epoch-safe, null-safe).
  Stream<List<PaymentMethodSummary>> watchPaymentMethodSummary({
    String? searchQuery,
    DateTime? date,
    String? channel,
    String? syncStatus,
    String? statusFilter,
  }) {
    final t = _database.transactions;
    final p = _database.transactionPayments;
    final m = _database.paymentMethods;

    final conditions = <String>['1 = 1'];
    final variables = <Variable>[];

    final cleanQuery = searchQuery?.trim();
    if (cleanQuery != null && cleanQuery.isNotEmpty) {
      final likePattern = '%${cleanQuery.toLowerCase()}%';
      conditions.add(
        "(LOWER(t.transaction_number) LIKE ? OR LOWER(COALESCE(t.promo_name, '')) LIKE ? OR LOWER(COALESCE(t.notes, '')) LIKE ?)",
      );
      variables.addAll([
        Variable.withString(likePattern),
        Variable.withString(likePattern),
        Variable.withString(likePattern),
      ]);
    }

    if (date != null) {
      final startOfDay = DateTime(date.year, date.month, date.day);
      final endOfDay = DateTime(
        date.year,
        date.month,
        date.day,
        23,
        59,
        59,
        999,
      );
      conditions.add('t.created_at >= ? AND t.created_at <= ?');
      variables.add(Variable.withDateTime(startOfDay));
      variables.add(Variable.withDateTime(endOfDay));
    }

    if (channel != null && channel.isNotEmpty) {
      conditions.add('t.channel = ?');
      variables.add(Variable.withString(channel));
    }

    if (syncStatus != null && syncStatus.isNotEmpty) {
      if (syncStatus == 'synced') {
        conditions.add('t.is_offline = 0');
      } else if (syncStatus == 'failed') {
        conditions.add("t.sync_status = 'failed'");
      } else if (syncStatus == 'pending') {
        conditions.add("t.is_offline = 1 AND t.sync_status != 'failed'");
      } else if (syncStatus == 'unsynced') {
        conditions.add('t.is_offline = 1');
      }
    }

    if (statusFilter == 'void') {
      conditions.add("t.status = 'void'");
    } else if (statusFilter == 'paid') {
      conditions.add("t.status != 'void' AND t.payment_status = 'paid'");
    } else {
      conditions.add("t.status != 'void'");
    }

    return _database
        .customSelect(
          '''
      SELECT
        MAX(m.id) AS payment_method_id,
        COALESCE(m.name, 'Tunai') AS method_name,
        COALESCE(SUM(COALESCE(p.amount, 0.0) - COALESCE(p.change_amount, 0.0)), 0.0) AS total_amount,
        COUNT(DISTINCT t.id) AS count
      FROM transactions t
      LEFT JOIN transaction_payments p ON p.transaction_id = t.id
      LEFT JOIN payment_methods m ON m.id = p.payment_method_id
      WHERE ${conditions.join(' AND ')}
      GROUP BY COALESCE(m.name, 'Tunai')
      HAVING COUNT(DISTINCT t.id) > 0
      ORDER BY total_amount DESC
      ''',
          variables: variables,
          readsFrom: {t, p, m},
        )
        .watch()
        .map((rows) {
          return rows.map((row) {
            return PaymentMethodSummary(
              row.read<String>('method_name'),
              row.readNullable<double>('total_amount') ?? 0.0,
              row.read<int>('count'),
              paymentMethodId: row.readNullable<String>('payment_method_id'),
            );
          }).toList();
        });
  }

  /// Mengambil riwayat transaksi historis milik device dari server (/v2/pos/transactions)
  /// lalu menyimpannya ke SQLite lokal tanpa menimpa transaksi offline/pending lokal.
  Future<RemoteTransactionFetchResult> fetchRemoteDeviceTransactions({
    String? searchQuery,
    DateTime? date,
    String? channel,
    String? paymentMethodId,
    String? statusFilter,
    int page = 1,
    int perPage = 30,
  }) async {
    try {
      final queryParams = <String, dynamic>{
        'page': page,
        'per_page': perPage,
      };
      if (searchQuery != null && searchQuery.trim().isNotEmpty) {
        queryParams['search'] = searchQuery.trim();
      }
      if (date != null) {
        queryParams['date'] = DateFormat('yyyy-MM-dd').format(date);
      }
      if (channel != null && channel.isNotEmpty) {
        queryParams['channel'] = channel;
      }
      if (paymentMethodId != null && paymentMethodId.isNotEmpty) {
        queryParams['payment_method_id'] = paymentMethodId;
      }
      if (statusFilter != null &&
          (statusFilter == 'paid' || statusFilter == 'void')) {
        queryParams['status'] = statusFilter;
      }

      final response = await _dioClient.dio.get(
        ApiEndpoints.transactionsV2,
        queryParameters: queryParams,
      );

      final body = response.data;
      if (body is! Map) {
        return const RemoteTransactionFetchResult(
          success: false,
          errorMessage: 'Format respons server tidak valid.',
        );
      }

      final data = body['data'];
      if (data is! Map) {
        return const RemoteTransactionFetchResult(
          success: false,
          errorMessage: 'Data transaksi tidak ditemukan pada respons server.',
        );
      }

      final rawTxs = data['transactions'];
      final txMaps = rawTxs is List
          ? rawTxs
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList()
          : const <Map<String, dynamic>>[];

      final meta = data['meta'] is Map
          ? Map<String, dynamic>.from(data['meta'] as Map)
          : const <String, dynamic>{};

      if (txMaps.isNotEmpty) {
        await _upsertSyncedTransactions(txMaps);
      }

      return RemoteTransactionFetchResult(
        success: true,
        fetchedCount: txMaps.length,
        totalRemote: _parseInt(meta['total'], fallback: txMaps.length),
        currentPage: _parseInt(meta['current_page'], fallback: page),
        hasMore: meta['has_more'] == true,
      );
    } on DioException catch (e) {
      final msg =
          (e.response?.data is Map
              ? e.response?.data['message']?.toString()
              : null) ??
          e.message ??
          'Gagal mengambil riwayat dari server.';
      return RemoteTransactionFetchResult(success: false, errorMessage: msg);
    } catch (e) {
      return RemoteTransactionFetchResult(
        success: false,
        errorMessage: 'Gagal memuat riwayat cloud: $e',
      );
    }
  }

  Future<void> _upsertSyncedTransactions(
    List<Map<String, dynamic>> txMaps,
  ) async {
    final txIds = txMaps
        .map((m) => m['id']?.toString() ?? '')
        .where((id) => id.isNotEmpty)
        .toList();
    if (txIds.isEmpty) return;

    await _database.transaction(() async {
      final knownPmIds = (await _database.select(_database.paymentMethods).get())
          .map((e) => e.id)
          .toSet();
      final knownPromoIds = (await _database.select(_database.promos).get())
          .map((e) => e.id)
          .toSet();
      final existingById = {
        for (final tx in await (_database.select(
          _database.transactions,
        )..where((t) => t.id.isIn(txIds))).get())
          tx.id: tx,
      };

      for (final txMap in txMaps) {
        final txId = txMap['id']?.toString();
        if (txId == null || txId.isEmpty) continue;

        final existing = existingById[txId];
        if (existing != null &&
            (existing.isOffline || existing.syncStatus != 'synced')) {
          continue;
        }

        final existingItems = await (_database.select(
          _database.transactionItems,
        )..where((t) => t.transactionId.equals(txId))).get();
        if (existingItems.isNotEmpty) {
          await (_database.delete(_database.transactionItemModifiers)..where(
            (t) => t.transactionItemId.isIn(
              existingItems.map((e) => e.id).toList(),
            ),
          )).go();
        }
        await (_database.delete(
          _database.transactionItems,
        )..where((t) => t.transactionId.equals(txId))).go();
        await (_database.delete(
          _database.transactionPayments,
        )..where((t) => t.transactionId.equals(txId))).go();
        await (_database.delete(
          _database.transactionPromos,
        )..where((t) => t.transactionId.equals(txId))).go();

        await _database
            .into(_database.transactions)
            .insertOnConflictUpdate(
              TransactionsCompanion(
                id: Value(txId),
                outletId: Value(txMap['outlet_id']?.toString() ?? ''),
                shiftId: Value(txMap['shift_id']?.toString()),
                customerId: Value(txMap['customer_id']?.toString()),
                cashierId: Value(
                  (txMap['cashier_id'] ?? txMap['created_by'])?.toString(),
                ),
                cashierName: Value(txMap['cashier_name']?.toString()),
                channel: Value(txMap['channel']?.toString() ?? 'pos'),
                type: Value(txMap['type']?.toString() ?? 'walk_in'),
                transactionNumber: Value(
                  txMap['transaction_number']?.toString() ?? txId,
                ),
                subtotal: Value(_parseDouble(txMap['subtotal'])),
                discountAmount: Value(_parseDouble(txMap['discount_amount'])),
                discountType: Value(txMap['discount_type']?.toString()),
                discountValue: txMap['discount_value'] != null
                    ? Value(_parseDouble(txMap['discount_value']))
                    : const Value.absent(),
                promoName: Value(txMap['promo_name']?.toString()),
                taxAmount: Value(_parseDouble(txMap['tax_amount'])),
                serviceChargeAmount: Value(
                  _parseDouble(txMap['service_charge_amount']),
                ),
                shippingFee: Value(_parseDouble(txMap['shipping_fee'])),
                total: Value(_parseDouble(txMap['total'])),
                paymentStatus: Value(
                  txMap['payment_status']?.toString() ?? 'paid',
                ),
                status: Value(txMap['status']?.toString() ?? 'completed'),
                notes: Value(txMap['notes']?.toString()),
                isOffline: const Value(false),
                offlineId: Value(txMap['offline_id']?.toString() ?? txId),
                syncStatus: const Value('synced'),
                createdAt: Value(
                  _parseDateTime(txMap['created_at']) ?? DateTime.now(),
                ),
                updatedAt: Value(_parseDateTime(txMap['updated_at'])),
              ),
            );

        final rawItems = txMap['items'];
        final items = rawItems is List
            ? rawItems
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
            : const <Map<String, dynamic>>[];

        for (var i = 0; i < items.length; i++) {
          final itemMap = items[i];
          final itemId = itemMap['id']?.toString().isNotEmpty == true
              ? itemMap['id'].toString()
              : '${txId}_item_$i';
          final rawMeta = itemMap['metadata'];
          final encodedMeta = rawMeta == null
              ? null
              : (rawMeta is String ? rawMeta : jsonEncode(rawMeta));

          await _database
              .into(_database.transactionItems)
              .insertOnConflictUpdate(
                TransactionItemsCompanion(
                  id: Value(itemId),
                  transactionId: Value(txId),
                  productId: Value(itemMap['product_id']?.toString()),
                  productItemId: Value(itemMap['product_item_id']?.toString()),
                  inventoryItemId: Value(
                    itemMap['inventory_item_id']?.toString(),
                  ),
                  variantGroupOptionId: Value(
                    itemMap['variant_group_option_id']?.toString(),
                  ),
                  productName: Value(
                    itemMap['product_name']?.toString() ?? 'Produk',
                  ),
                  price: Value(_parseDouble(itemMap['price'])),
                  qty: Value(_parseDouble(itemMap['qty'], fallback: 1.0)),
                  discountType: Value(itemMap['discount_type']?.toString()),
                  discountValue: itemMap['discount_value'] != null
                      ? Value(_parseDouble(itemMap['discount_value']))
                      : const Value.absent(),
                  discountAmount: Value(
                    _parseDouble(itemMap['discount_amount']),
                  ),
                  promoName: Value(itemMap['promo_name']?.toString()),
                  subtotal: Value(_parseDouble(itemMap['subtotal'])),
                  notes: Value(itemMap['notes']?.toString()),
                  metadata: Value(encodedMeta),
                  createdAt: Value(
                    _parseDateTime(itemMap['created_at']) ?? DateTime.now(),
                  ),
                ),
              );

          final rawMods = itemMap['modifiers'];
          final mods = rawMods is List
              ? rawMods
                    .whereType<Map>()
                    .map((e) => Map<String, dynamic>.from(e))
                    .toList()
              : const <Map<String, dynamic>>[];
          for (var mIdx = 0; mIdx < mods.length; mIdx++) {
            final modMap = mods[mIdx];
            final modId = modMap['id']?.toString().isNotEmpty == true
                ? modMap['id'].toString()
                : '${itemId}_mod_$mIdx';
            await _database
                .into(_database.transactionItemModifiers)
                .insertOnConflictUpdate(
                  TransactionItemModifiersCompanion(
                    id: Value(modId),
                    transactionItemId: Value(itemId),
                    modifierOptionId: Value(
                      modMap['modifier_option_id']?.toString(),
                    ),
                    modifierName: Value(
                      modMap['modifier_name']?.toString() ?? 'Modifier',
                    ),
                    price: Value(_parseDouble(modMap['price'])),
                    qty: Value(_parseDouble(modMap['qty'], fallback: 1.0)),
                  ),
                );
          }
        }

        final rawPayments = txMap['payments'];
        final payments = rawPayments is List
            ? rawPayments
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
            : const <Map<String, dynamic>>[];
        for (var pIdx = 0; pIdx < payments.length; pIdx++) {
          final payMap = payments[pIdx];
          final payId = payMap['id']?.toString().isNotEmpty == true
              ? payMap['id'].toString()
              : '${txId}_pay_$pIdx';
          final rawPmId = payMap['payment_method_id']?.toString();
          final resolvedPmId =
              (rawPmId != null && knownPmIds.contains(rawPmId))
              ? rawPmId
              : null;

          await _database
              .into(_database.transactionPayments)
              .insertOnConflictUpdate(
                TransactionPaymentsCompanion(
                  id: Value(payId),
                  transactionId: Value(txId),
                  paymentMethodId: Value(resolvedPmId),
                  amount: Value(_parseDouble(payMap['amount'])),
                  changeAmount: Value(_parseDouble(payMap['change_amount'])),
                  paymentReference: Value(
                    payMap['payment_reference']?.toString(),
                  ),
                  paidAt: Value(
                    _parseDateTime(payMap['paid_at']) ?? DateTime.now(),
                  ),
                ),
              );
        }

        final rawPromos = txMap['promos'];
        final promos = rawPromos is List
            ? rawPromos
                  .whereType<Map>()
                  .map((e) => Map<String, dynamic>.from(e))
                  .toList()
            : const <Map<String, dynamic>>[];
        for (var prIdx = 0; prIdx < promos.length; prIdx++) {
          final prMap = promos[prIdx];
          final prId = prMap['id']?.toString().isNotEmpty == true
              ? prMap['id'].toString()
              : '${txId}_promo_$prIdx';
          final rawPromoRefId = prMap['promo_id']?.toString();
          final resolvedPromoRefId =
              (rawPromoRefId != null && knownPromoIds.contains(rawPromoRefId))
              ? rawPromoRefId
              : null;

          await _database
              .into(_database.transactionPromos)
              .insertOnConflictUpdate(
                TransactionPromosCompanion(
                  id: Value(prId),
                  transactionId: Value(txId),
                  promoId: Value(resolvedPromoRefId),
                  promoName: Value(prMap['promo_name']?.toString() ?? 'Promo'),
                  promoCode: Value(prMap['promo_code']?.toString()),
                  discountType: Value(
                    prMap['discount_type']?.toString() ?? 'fixed',
                  ),
                  discountValue: Value(_parseDouble(prMap['discount_value'])),
                  discountAmount: Value(_parseDouble(prMap['discount_amount'])),
                  createdAt: Value(
                    _parseDateTime(prMap['created_at']) ?? DateTime.now(),
                  ),
                ),
              );
        }
      }
    });
  }

  static double _parseDouble(dynamic value, {double fallback = 0.0}) {
    if (value == null) return fallback;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? fallback;
  }

  static int _parseInt(dynamic value, {int fallback = 0}) {
    if (value == null) return fallback;
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? fallback;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  /// Mengambil rincian lengkap transaksi
  Future<TransactionDetailData?> getTransactionDetails(
    String transactionId,
  ) async {
    final tx = await (_database.select(
      _database.transactions,
    )..where((t) => t.id.equals(transactionId))).getSingleOrNull();

    if (tx == null) return null;

    final items = await (_database.select(
      _database.transactionItems,
    )..where((i) => i.transactionId.equals(transactionId))).get();

    final Map<String, List<TransactionItemModifier>> modifiersByItemId = {};
    for (final item in items) {
      final mods = await (_database.select(
        _database.transactionItemModifiers,
      )..where((m) => m.transactionItemId.equals(item.id))).get();
      modifiersByItemId[item.id] = mods;
    }

    final payments = await (_database.select(
      _database.transactionPayments,
    )..where((p) => p.transactionId.equals(transactionId))).get();

    final pmIds = payments
        .map((p) => p.paymentMethodId)
        .whereType<String>()
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    final List<PaymentMethod> paymentMethods = [];
    if (pmIds.isNotEmpty) {
      final rows = await (_database.select(
        _database.paymentMethods,
      )..where((m) => m.id.isIn(pmIds))).get();
      final byId = {for (final r in rows) r.id: r};
      final seenIds = <String>{};
      for (final p in payments) {
        final pmId = p.paymentMethodId;
        if (pmId != null && seenIds.add(pmId) && byId.containsKey(pmId)) {
          paymentMethods.add(byId[pmId]!);
        }
      }
    }
    final PaymentMethod? paymentMethod =
        paymentMethods.isNotEmpty ? paymentMethods.first : null;

    final promo = await (_database.select(
      _database.transactionPromos,
    )
      ..where((p) => p.transactionId.equals(transactionId))
      ..limit(1))
        .getSingleOrNull();

    Customer? customer;
    if (tx.customerId != null) {
      customer = await (_database.select(
        _database.customers,
      )..where((c) => c.id.equals(tx.customerId!))).getSingleOrNull();
    }

    return TransactionDetailData(
      transaction: tx,
      items: items,
      modifiersByItemId: modifiersByItemId,
      payments: payments,
      promo: promo,
      paymentMethod: paymentMethod,
      paymentMethods: paymentMethods,
      customer: customer,
    );
  }

  /// Memantau metode pembayaran aktif dari master data
  Stream<List<PaymentMethod>> watchActivePaymentMethods() {
    return (_database.select(_database.paymentMethods)
          ..where((m) => m.isActive.equals(true))
          ..orderBy([
            (m) => OrderingTerm(expression: m.name, mode: OrderingMode.asc),
          ]))
        .watch();
  }

  /// Memantau promo aktif dari master data
  Stream<List<Promo>> watchActivePromos() {
    final now = DateTime.now();
    return (_database.select(_database.promos)
          ..where((p) => p.status.equals('active'))
          ..orderBy([(p) => OrderingTerm(expression: p.name)]))
        .watch()
        .map((promos) {
          return promos.where((p) {
            if (p.startDate != null && p.startDate!.isAfter(now)) return false;
            if (p.endDate != null) {
              final endOfEndDay = DateTime(
                p.endDate!.year,
                p.endDate!.month,
                p.endDate!.day,
                23,
                59,
                59,
              );
              if (endOfEndDay.isBefore(now)) return false;
            }
            return true;
          }).toList();
        });
  }

  /// Memantau data pelanggan
  Stream<List<Customer>> watchCustomers() {
    return (_database.select(
      _database.customers,
    )..orderBy([(c) => OrderingTerm(expression: c.name)])).watch();
  }

  /// Mencari data pelanggan berdasarkan nomor telepon atau barcode/kode member
  Future<Customer?> findCustomerByPhoneOrCode(String query) async {
    final clean = query.trim();
    if (clean.isEmpty) return null;
    return (_database.select(_database.customers)
          ..where((c) => c.phone.equals(clean) | c.code.equals(clean))
          ..limit(1))
        .getSingleOrNull();
  }

  /// Membatalkan (Void) transaksi kasir baik secara lokal maupun ke backend.
  /// Memprioritaskan bukti HMAC device-bound (tanpa plaintext PIN di `sync_outbox`).
  Future<({bool success, String message})> voidTransaction({
    required String transactionId,
    required String reason,
    String? notes,
    String? supervisorId,
    String? supervisorPin,
    String? supervisorAuthorizedAt,
    String? supervisorAuthProof,
    String? actorUserId,
  }) async {
    try {
      final now = DateTime.now();
      final existingTx = await (_database.select(_database.transactions)
            ..where((t) => t.id.equals(transactionId)))
          .getSingleOrNull();

      if (existingTx == null) {
        return (success: false, message: 'Transaksi tidak ditemukan.');
      }

      final fullNotes = notes != null && notes.isNotEmpty
          ? '[VOID] Alasan: $reason | Catatan: $notes'
          : '[VOID] Alasan: $reason';

      final hasHmacProof =
          supervisorAuthProof != null &&
          supervisorAuthProof.isNotEmpty &&
          supervisorAuthorizedAt != null &&
          supervisorAuthorizedAt.isNotEmpty;

      // 1. Atomic local void + positive stock reservation + outbox enqueue
      await _database.transaction(() async {
        await (_database.update(_database.transactions)
              ..where((t) => t.id.equals(transactionId)))
            .write(
              TransactionsCompanion(
                status: Value(TransactionStatus.voided.value),
                notes: Value(fullNotes),
                isOffline: const Value(true),
                syncStatus: const Value('pending'),
                updatedAt: Value(now),
              ),
            );

        final txItems = await (_database.select(
          _database.transactionItems,
        )..where((i) => i.transactionId.equals(transactionId))).get();

        final voidReservations = <StockReservationInput>[];
        for (final item in txItems) {
          final invId = item.inventoryItemId;
          if (invId == null || invId.isEmpty) continue;
          final inv = await (_database.select(_database.inventories)
                ..where((i) => i.id.equals(invId))
                ..limit(1))
              .getSingleOrNull();
          if (inv != null && inv.trackInventory) {
            voidReservations.add(
              StockReservationInput(
                inventoryItemId: invId,
                deltaQty: item.qty, // Positive delta restores effective local stock
              ),
            );
          }
        }

        await _outboxDao.enqueueOperation(
          idempotencyKey: 'tx-void-$transactionId',
          operationType: 'transaction.void',
          entityId: transactionId,
          occurredAt: now,
          payload: {
            'transaction_id': transactionId,
            if (actorUserId != null && actorUserId.isNotEmpty)
              'user_id': actorUserId,
            'reason': reason,
            if (notes != null && notes.isNotEmpty) 'notes': notes,
            'supervisor_id': ?supervisorId,
            if (hasHmacProof) ...{
              'supervisor_authorized_at': supervisorAuthorizedAt,
              'supervisor_auth_proof': supervisorAuthProof,
            } else if (supervisorPin != null && supervisorPin.isNotEmpty)
              'supervisor_pin': supervisorPin,
          },
          stockReservations: voidReservations,
        );
      });

      _onOutboxEnqueued?.call(SyncTrigger.voidTx);

      return (success: true, message: 'Transaksi berhasil dibatalkan (void).');
    } catch (e) {
      debugPrint('Error voiding transaction: $e');
      return (success: false, message: 'Gagal membatalkan transaksi: $e');
    }
  }

  /// Koreksi metode pembayaran transaksi pada Shift Aktif secara offline-first.
  /// Mengganti `transaction_payments` secara atomik dan men-enqueue `transaction.payment_update`
  /// tanpa pernah menyimpan plaintext PIN supervisor di `sync_outbox`.
  Future<({bool success, String message})> updateTransactionPayments({
    required String transactionId,
    required List<({
      String paymentMethodId,
      double amount,
      double changeAmount,
      String? paymentReference,
    })> payments,
    required String reason,
    String? actorUserId,
    SupervisorAuthProof? supervisorProof,
  }) async {
    try {
      final trimmedReason = reason.trim();
      if (trimmedReason.isEmpty) {
        return (success: false, message: 'Alasan koreksi metode pembayaran wajib diisi.');
      }
      if (payments.isEmpty) {
        return (success: false, message: 'Minimal satu metode pembayaran wajib dipilih.');
      }

      final tx = await (_database.select(_database.transactions)
            ..where((t) => t.id.equals(transactionId))
            ..limit(1))
          .getSingleOrNull();
      if (tx == null) {
        return (success: false, message: 'Transaksi tidak ditemukan.');
      }
      if (tx.status != TransactionStatus.completed.value && tx.status != 'paid') {
        return (
          success: false,
          message: 'Hanya transaksi selesai yang dapat diubah metode pembayarannya.',
        );
      }
      if (tx.shiftId == null || tx.shiftId!.isEmpty) {
        return (
          success: false,
          message: 'Transaksi tidak memiliki shift aktif terkait.',
        );
      }
      final shift = await (_database.select(_database.shifts)
            ..where((s) => s.id.equals(tx.shiftId!))
            ..limit(1))
          .getSingleOrNull();
      if (shift == null || shift.status != 'open') {
        return (
          success: false,
          message: 'Shift sudah ditutup. Koreksi metode pembayaran dari POS hanya diizinkan pada shift aktif.',
        );
      }

      // Validasi nominal bersih & referensi wajib
      final methodIds = payments.map((p) => p.paymentMethodId).toSet().toList();
      final methods = await (_database.select(_database.paymentMethods)
            ..where((m) => m.id.isIn(methodIds)))
          .get();
      final methodMap = {for (final m in methods) m.id: m};

      double netSum = 0.0;
      for (final p in payments) {
        final pm = methodMap[p.paymentMethodId];
        if (pm == null) {
          return (success: false, message: 'Metode pembayaran tidak valid.');
        }
        if (p.amount <= 0) {
          return (success: false, message: 'Nominal pembayaran harus lebih dari 0.');
        }
        final isCash = pm.type.toLowerCase() == 'cash' ||
            pm.name.toLowerCase().contains('tunai');
        if (!isCash && p.changeAmount > 0.0001) {
          return (
            success: false,
            message: 'Metode ${pm.name} tidak mendukung uang kembalian.',
          );
        }
        if (pm.referencePolicy.toLowerCase() == 'mandatory' &&
            (p.paymentReference == null || p.paymentReference!.trim().isEmpty)) {
          return (
            success: false,
            message: 'Nomor referensi wajib diisi untuk ${pm.name}.',
          );
        }
        netSum += (p.amount - p.changeAmount).clamp(0.0, p.amount);
      }

      if ((netSum - tx.total).abs() > 0.01) {
        return (
          success: false,
          message: 'Total pembayaran bersih harus sama dengan total transaksi.',
        );
      }

      final now = DateTime.now();
      final outboxKey =
          'tx-pay-upd-$transactionId-${now.microsecondsSinceEpoch}';

      await _database.transaction(() async {
        final existingPayments = await (_database.select(
          _database.transactionPayments,
        )..where((p) => p.transactionId.equals(transactionId))).get();
        final earliestPaidAt = existingPayments.isNotEmpty
            ? existingPayments
                .map((e) => e.paidAt)
                .reduce((a, b) => a.isBefore(b) ? a : b)
            : tx.createdAt;

        await (_database.delete(_database.transactionPayments)
              ..where((p) => p.transactionId.equals(transactionId)))
            .go();

        final paymentsPayload = <Map<String, dynamic>>[];
        for (final p in payments) {
          final pm = methodMap[p.paymentMethodId]!;
          final isHiddenRef = pm.referencePolicy.toLowerCase() == 'hidden';
          final cleanRef = (!isHiddenRef &&
                  p.paymentReference != null &&
                  p.paymentReference!.trim().isNotEmpty)
              ? p.paymentReference!.trim()
              : null;
          final payId = _uuid.v4();

          await _database.into(_database.transactionPayments).insert(
                TransactionPaymentsCompanion.insert(
                  id: payId,
                  transactionId: transactionId,
                  paymentMethodId: Value(p.paymentMethodId),
                  amount: p.amount,
                  changeAmount: Value(p.changeAmount),
                  paymentReference: Value(cleanRef),
                  paidAt: Value(earliestPaidAt),
                ),
              );

          paymentsPayload.add({
            'payment_method_id': p.paymentMethodId,
            'amount': p.amount,
            'change_amount': p.changeAmount,
            'payment_reference': cleanRef,
            'paid_at': earliestPaidAt.toUtc().toIso8601String(),
          });
        }

        await (_database.update(_database.transactions)
              ..where((t) => t.id.equals(transactionId)))
            .write(
              TransactionsCompanion(
                isOffline: const Value(true),
                syncStatus: const Value('pending'),
                updatedAt: Value(now),
              ),
            );

        await _outboxDao.enqueueOperation(
          idempotencyKey: outboxKey,
          operationType: 'transaction.payment_update',
          entityId: transactionId,
          occurredAt: now,
          payload: {
            'transaction_id': transactionId,
            if (actorUserId != null && actorUserId.isNotEmpty)
              'cashier_id': actorUserId,
            'reason': trimmedReason,
            'payments': paymentsPayload,
            if (supervisorProof != null) ...supervisorProof.toPayloadFields(),
          },
        );
      });

      _onOutboxEnqueued?.call(SyncTrigger.checkout);

      return (
        success: true,
        message: 'Metode pembayaran berhasil diperbarui.',
      );
    } catch (e) {
      debugPrint('Error updating transaction payments: $e');
      return (success: false, message: 'Gagal memperbarui metode pembayaran: $e');
    }
  }
}

class PaymentMethodSummary {
  final String? paymentMethodId;
  final String methodName;
  final double totalAmount;
  final int count;

  PaymentMethodSummary(
    this.methodName,
    this.totalAmount,
    this.count, {
    this.paymentMethodId,
  });
}
