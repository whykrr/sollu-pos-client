import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:sollu_pos_client/core/database/app_database.dart';
import 'package:sollu_pos_client/core/network/api_endpoints.dart';
import 'package:sollu_pos_client/core/network/dio_client.dart';
import 'package:sollu_pos_client/core/services/outlet_settings_service.dart';
import 'package:sollu_pos_client/core/services/secure_storage_service.dart';
import 'package:sollu_pos_client/core/sync/data/sync_outbox_dao.dart';
import 'package:sollu_pos_client/core/sync/models/sync_models.dart';

class SyncPullExecutor {
  final Dio _dio;
  final DioClient? _dioClient;
  final AppDatabase _db;
  final SyncOutboxDao _outboxDao;
  final OutletSettingsService _outletSettingsService;
  final SecureStorageService? secureStorage;

  SyncPullExecutor(
    this._dio,
    this._db,
    this._outboxDao,
    this._outletSettingsService, {
    this._dioClient,
    this.secureStorage,
  });

  /// Pulls master data & stock balances from `GET /v2/pos/sync/pull`.
  /// Uses server-only cursor from `sync_states`; never writes client local clock.
  Future<SyncPullResult> pull({
    bool full = false,
    List<String>? entities,
  }) async {
    final syncState = await _outboxDao.getSyncState();
    final cursor = full ? null : syncState?.serverCursor;
    final bool isFullMode = full || cursor == null || cursor.isEmpty;
    final bool hasActiveShift = await _outboxDao.hasOpenLocalShift();

    final queryParams = <String, dynamic>{
      'has_active_shift': hasActiveShift ? '1' : '0',
    };
    if (isFullMode) {
      queryParams['full'] = '1';
    } else {
      queryParams['cursor'] = cursor;
      if (entities != null && entities.isNotEmpty) {
        queryParams['entities'] = entities.join(',');
      }
    }

    try {
      final response = await _dio.get(
        ApiEndpoints.syncV2Pull,
        queryParameters: queryParams,
      );

      final data = response.data?['data'] as Map<String, dynamic>? ?? {};
      final mode = data['mode']?.toString() ?? (isFullMode ? 'full' : 'delta');
      final serverCursor = data['server_cursor']?.toString();

      if (mode == 'full') {
        final snapshot = data['snapshot'] as Map<String, dynamic>? ?? {};
        final summary = await _applyFullSnapshot(snapshot);

        // Settings & logo download run OUTSIDE SQLite transaction (no DB lock during network I/O)
        await _outletSettingsService.syncSettingsPayload(
          data: snapshot,
          dioClient: _dioClient,
        );

        if (serverCursor != null && serverCursor.isNotEmpty) {
          await _outboxDao.saveServerCursor(
            serverCursor: serverCursor,
            isFullSync: true,
          );
        }

        return SyncPullResult(
          success: true,
          mode: 'full',
          serverCursor: serverCursor,
          summary: summary,
        );
      } else {
        final changes = data['changes'] as Map<String, dynamic>? ?? {};
        final deletions = data['deletions'] as Map<String, dynamic>? ?? {};
        final settings = data['settings'] as Map<String, dynamic>? ?? {};

        final summary = await _applyDelta(changes, deletions);

        if (settings.isNotEmpty) {
          await _outletSettingsService.syncSettingsPayload(
            data: settings,
            dioClient: _dioClient,
          );
        }

        if (serverCursor != null && serverCursor.isNotEmpty) {
          await _outboxDao.saveServerCursor(
            serverCursor: serverCursor,
            isFullSync: false,
          );
        }

        return SyncPullResult(
          success: true,
          mode: 'delta',
          serverCursor: serverCursor,
          summary: summary,
        );
      }
    } on DioException catch (e) {
      final errMsg = _formatDioError(e);
      debugPrint('[SyncPullExecutor] Pull failed: $errMsg');
      await _outboxDao.recordSyncStateError(errMsg);
      return SyncPullResult(
        success: false,
        mode: isFullMode ? 'full' : 'delta',
        errorMessage: errMsg,
      );
    } catch (e) {
      final errMsg = e.toString();
      debugPrint('[SyncPullExecutor] Unexpected pull error: $errMsg');
      await _outboxDao.recordSyncStateError(errMsg);
      return SyncPullResult(
        success: false,
        mode: isFullMode ? 'full' : 'delta',
        errorMessage: errMsg,
      );
    }
  }

  Future<String> _applyFullSnapshot(Map<String, dynamic> snapshot) async {
    final categories = _asMapList(snapshot['product_categories']);
    final products = _asMapList(snapshot['products']);
    final outletProducts = _asMapList(snapshot['outlet_products']);
    final productItems = _asMapList(snapshot['product_items']);
    final variantGroups = _asMapList(snapshot['variant_groups']);
    final variantGroupOptions = _asMapList(snapshot['variant_group_options']);
    final productItemVarOpts = _asMapList(
      snapshot['product_item_variant_group_options'],
    );
    final invItemVarOpts = _asMapList(
      snapshot['inventory_item_variant_group_options'],
    );
    final modifierGroups = _asMapList(snapshot['modifier_groups']);
    final productModifierGroups = _asMapList(
      snapshot['product_modifier_groups'],
    );
    final modifierOptions = _asMapList(snapshot['modifier_options']);
    final productPrices = _asMapList(snapshot['product_prices']);
    final inventoryItems = _asMapList(snapshot['inventory_items']);
    final inventoryBalances = _asMapList(snapshot['inventory_balances']);
    final paymentMethods = _asMapList(snapshot['payment_methods']);
    final employees = _asMapList(snapshot['employees']);
    final promos = _asMapList(snapshot['promos']);
    final customers = _asMapList(snapshot['customers']);

    // Build lookup maps
    final outletAvailabilityByProduct = <String, bool>{};
    for (final op in outletProducts) {
      final pid = op['product_id']?.toString();
      if (pid != null) {
        final enabled = _toBool(op['is_enabled'], defaultValue: true);
        final avail = _toBool(op['is_available'], defaultValue: true);
        outletAvailabilityByProduct[pid] = enabled && avail;
      }
    }

    final stockByInvId = <String, double>{};
    final minStockByInvId = <String, double>{};
    final avgCostByInvId = <String, double>{};
    final lastPurchaseCostByInvId = <String, double>{};
    final lastPurchasedAtByInvId = <String, DateTime>{};
    final totalValueByInvId = <String, double>{};
    for (final b in inventoryBalances) {
      final invId = b['inventory_item_id']?.toString();
      if (invId == null) continue;
      final qty = _toDouble(b['current_stock']);
      stockByInvId[invId] = (stockByInvId[invId] ?? 0.0) + qty;
      if (b['minimum_stock'] != null) {
        minStockByInvId[invId] = _toDouble(b['minimum_stock']);
      }
      final avg = _toDouble(b['average_cost']);
      if (avg > 0) {
        avgCostByInvId[invId] = avg;
      }
      if (b['last_purchase_cost'] != null) {
        lastPurchaseCostByInvId[invId] = _toDouble(b['last_purchase_cost']);
      }
      final purchasedAt = _toDateTime(b['last_purchased_at']);
      if (purchasedAt != null) {
        lastPurchasedAtByInvId[invId] = purchasedAt;
      }
      if (b['total_value'] != null) {
        totalValueByInvId[invId] = _toDouble(b['total_value']);
      }
    }

    final categoryNameById = <String, String>{
      for (final c in categories)
        if (c['id'] != null) c['id'].toString(): (c['name']?.toString() ?? ''),
    };
    final categoryNameByProductId = <String, String>{};
    for (final p in products) {
      final pid = p['id']?.toString();
      final cid = (p['product_category_id'] ?? p['category_id'])?.toString();
      if (pid != null && cid != null && categoryNameById.containsKey(cid)) {
        categoryNameByProductId[pid] = categoryNameById[cid]!;
      }
    }
    final productItemMetaById = <String, Map<String, dynamic>>{
      for (final pi in productItems)
        if (pi['id'] != null) pi['id'].toString(): pi,
    };

    final fallbackPriceByProduct = <String, double>{};
    for (final pr in productPrices) {
      final pid = pr['product_id']?.toString();
      if (pid != null && !fallbackPriceByProduct.containsKey(pid)) {
        fallbackPriceByProduct[pid] = _toDouble(pr['amount']);
      }
    }

    await _db.transaction(() async {
      // Clear master tables ONLY (NEVER touch transactions, shifts, outbox, or local_stock_reservations!)
      await _db.delete(_db.productItemVariantGroupOptions).go();
      await _db.delete(_db.inventoryItemVariantGroupOptions).go();
      await _db.delete(_db.productModifierGroups).go();
      await _db.delete(_db.modifierOptions).go();
      await _db.delete(_db.modifierGroups).go();
      await _db.delete(_db.variantGroupOptions).go();
      await _db.delete(_db.variantGroups).go();
      await _db.delete(_db.productPrices).go();
      await _db.delete(_db.inventories).go();
      await _db.delete(_db.productItems).go();
      await _db.delete(_db.products).go();
      await _db.delete(_db.productCategories).go();
      await _db.delete(_db.paymentMethods).go();
      await _db.delete(_db.promos).go();
      await _db.delete(_db.customers).go();
      if (employees.isNotEmpty) {
        await _db.delete(_db.employees).go();
      }

      await _db.batch((batch) {
        batch.insertAllOnConflictUpdate(
          _db.productCategories,
          categories.map(_mapCategory).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.products,
          products
              .map(
                (p) => _mapProduct(
                  p,
                  outletAvailability: outletAvailabilityByProduct[p['id']?.toString()],
                  fallbackPrice: fallbackPriceByProduct[p['id']?.toString()],
                ),
              )
              .toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.productItems,
          productItems.map(_mapProductItem).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.variantGroups,
          variantGroups.map(_mapVariantGroup).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.variantGroupOptions,
          variantGroupOptions.map(_mapVariantGroupOption).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.productItemVariantGroupOptions,
          productItemVarOpts.map(_mapProductItemVarOpt).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.modifierGroups,
          modifierGroups.map(_mapModifierGroup).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.productModifierGroups,
          productModifierGroups.map(_mapProductModifierGroup).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.modifierOptions,
          modifierOptions.map(_mapModifierOption).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.inventories,
          inventoryItems
              .map(
                (inv) {
                  final invId = inv['id']?.toString();
                  final piId = inv['product_item_id']?.toString();
                  final piMeta = piId != null ? productItemMetaById[piId] : null;
                  final pid = (inv['product_id'] ?? piMeta?['product_id'])
                      ?.toString();
                  return _mapInventory(
                    inv,
                    stock: stockByInvId[invId] ?? 0.0,
                    minimumStock: minStockByInvId[invId],
                    averageCost: avgCostByInvId[invId],
                    lastPurchaseCost: lastPurchaseCostByInvId[invId],
                    lastPurchasedAt: lastPurchasedAtByInvId[invId],
                    totalValue: totalValueByInvId[invId],
                    itemType: piMeta?['item_type']?.toString(),
                    categoryName: pid != null ? categoryNameByProductId[pid] : null,
                    fallbackProductId: pid,
                    fallbackProductItemId: piId,
                  );
                },
              )
              .toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.inventoryItemVariantGroupOptions,
          invItemVarOpts.map(_mapInvItemVarOpt).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.productPrices,
          productPrices.map(_mapProductPrice).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.paymentMethods,
          paymentMethods.map(_mapPaymentMethod).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.employees,
          employees.map(_mapEmployee).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.promos,
          promos.map(_mapPromo).toList(),
        );
        batch.insertAllOnConflictUpdate(
          _db.customers,
          customers.map(_mapCustomer).toList(),
        );
      });

      await _applyShiftRecoveryInTx(
        activeShiftRaw: snapshot['active_shift'],
        lastClosedShiftRaw: snapshot['last_closed_shift'],
      );
    });

    await _persistDeviceMetadata(snapshot['device']);

    final recoveredShiftMsg =
        snapshot['active_shift'] is Map ? ', shift aktif dipulihkan' : '';
    return 'Full: ${products.length} produk, ${inventoryItems.length} stok, ${employees.length} kasir$recoveredShiftMsg';
  }

  Future<String> _applyDelta(
    Map<String, dynamic> changes,
    Map<String, dynamic> deletions,
  ) async {
    final deletedProductIds = _asStringList(deletions['product_ids']);
    final deletedProductItemIds = _asStringList(deletions['product_item_ids']);

    final updatedProducts = _asMapList(changes['products']);
    final updatedProductItems = _asMapList(changes['product_items']);
    final updatedPrices = _asMapList(changes['prices']);
    final updatedBalances = _asMapList(changes['inventory_balances']);
    final updatedVariantGroups = _asMapList(changes['variant_groups']);
    final updatedVariantGroupOptions = _asMapList(
      changes['variant_group_options'],
    );
    final updatedProductItemVarOpts = _asMapList(
      changes['product_item_variant_group_options'],
    );
    final updatedProductModifierGroups = _asMapList(
      changes['product_modifier_groups'],
    );
    final updatedModifierGroups = _asMapList(changes['modifier_groups']);
    final updatedModifierOptions = _asMapList(changes['modifier_options']);
    final updatedCategories = _asMapList(changes['categories']);
    final updatedPaymentMethods = _asMapList(changes['payment_methods']);
    final updatedPromos = _asMapList(changes['promos']);
    final updatedCustomers = _asMapList(changes['customers']);
    final updatedEmployees = _asMapList(changes['employees']);
    final updatedShifts = _asMapList(changes['shifts']);

    await _db.transaction(() async {
      // 1. Tombstones
      if (deletedProductItemIds.isNotEmpty) {
        final itemInvs = await (_db.select(_db.inventories)
              ..where((t) => t.productItemId.isIn(deletedProductItemIds)))
            .get();
        for (final inv in itemInvs) {
          await _deactivateOrDeleteInventoryInTx(inv.id);
        }
        await (_db.delete(
          _db.productItemVariantGroupOptions,
        )..where((t) => t.productItemId.isIn(deletedProductItemIds))).go();
        await (_db.delete(
          _db.productPrices,
        )..where((t) => t.productItemId.isIn(deletedProductItemIds))).go();
        await (_db.delete(
          _db.productItems,
        )..where((t) => t.id.isIn(deletedProductItemIds))).go();
      }
      if (deletedProductIds.isNotEmpty) {
        final prodInvs = await (_db.select(_db.inventories)
              ..where((t) => t.productId.isIn(deletedProductIds)))
            .get();
        for (final inv in prodInvs) {
          await _deactivateOrDeleteInventoryInTx(inv.id);
        }
        final prodItems = await (_db.select(_db.productItems)
              ..where((t) => t.productId.isIn(deletedProductIds)))
            .get();
        if (prodItems.isNotEmpty) {
          final pItemIds = prodItems.map((e) => e.id).toList();
          await (_db.delete(_db.productItemVariantGroupOptions)
                ..where((t) => t.productItemId.isIn(pItemIds)))
              .go();
        }
        final vGroups = await (_db.select(_db.variantGroups)
              ..where((t) => t.productId.isIn(deletedProductIds)))
            .get();
        if (vGroups.isNotEmpty) {
          final vgIds = vGroups.map((e) => e.id).toList();
          await (_db.delete(_db.variantGroupOptions)
                ..where((t) => t.variantGroupId.isIn(vgIds)))
              .go();
          await (_db.delete(_db.variantGroups)
                ..where((t) => t.productId.isIn(deletedProductIds)))
              .go();
        }
        await (_db.delete(_db.productModifierGroups)
              ..where((t) => t.productId.isIn(deletedProductIds)))
            .go();
        await (_db.delete(
          _db.productPrices,
        )..where((t) => t.productId.isIn(deletedProductIds))).go();
        await (_db.delete(
          _db.productItems,
        )..where((t) => t.productId.isIn(deletedProductIds))).go();
        await (_db.delete(
          _db.products,
        )..where((t) => t.id.isIn(deletedProductIds))).go();
      }

      // 1b. Replace stale product_prices per affected product_id so hard-deleted server prices never accumulate
      if (updatedPrices.isNotEmpty) {
        final priceProductIds = updatedPrices
            .map((pr) => pr['product_id']?.toString())
            .whereType<String>()
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList();
        if (priceProductIds.isNotEmpty) {
          await (_db.delete(_db.productPrices)
                ..where((t) => t.productId.isIn(priceProductIds)))
              .go();
        }
      }

      // 1c. Replace variant/modifier graph for affected products when present in delta payload
      final affectedProductIds = <String>{
        ...updatedProducts
            .map((p) => p['id']?.toString())
            .whereType<String>()
            .where((id) => id.isNotEmpty),
        ...updatedProductItems
            .map((pi) => pi['product_id']?.toString())
            .whereType<String>()
            .where((id) => id.isNotEmpty),
        ...updatedVariantGroups
            .map((vg) => vg['product_id']?.toString())
            .whereType<String>()
            .where((id) => id.isNotEmpty),
      }.toList();

      if (changes.containsKey('variant_groups') && affectedProductIds.isNotEmpty) {
        final existingItems = await (_db.select(_db.productItems)
              ..where((t) => t.productId.isIn(affectedProductIds)))
            .get();
        if (existingItems.isNotEmpty) {
          await (_db.delete(_db.productItemVariantGroupOptions)
                ..where(
                  (t) => t.productItemId.isIn(
                    existingItems.map((e) => e.id).toList(),
                  ),
                ))
              .go();
        }
        final existingGroups = await (_db.select(_db.variantGroups)
              ..where((t) => t.productId.isIn(affectedProductIds)))
            .get();
        if (existingGroups.isNotEmpty) {
          await (_db.delete(_db.variantGroupOptions)
                ..where(
                  (t) => t.variantGroupId.isIn(
                    existingGroups.map((e) => e.id).toList(),
                  ),
                ))
              .go();
          await (_db.delete(_db.variantGroups)
                ..where((t) => t.productId.isIn(affectedProductIds)))
              .go();
        }
      }

      if (changes.containsKey('product_modifier_groups') &&
          affectedProductIds.isNotEmpty) {
        await (_db.delete(_db.productModifierGroups)
              ..where((t) => t.productId.isIn(affectedProductIds)))
            .go();
      }

      // Replace modifier_options per updated modifier_group_id so hard-deleted server options never remain stale
      if (updatedModifierGroups.isNotEmpty) {
        final updatedModGroupIds = updatedModifierGroups
            .map((mg) => mg['id']?.toString())
            .whereType<String>()
            .where((id) => id.isNotEmpty)
            .toSet()
            .toList();
        if (updatedModGroupIds.isNotEmpty) {
          await (_db.delete(_db.modifierOptions)
                ..where((t) => t.modifierGroupId.isIn(updatedModGroupIds)))
              .go();
        }
      }

      // 2. Upsert master changes
      await _db.batch((batch) {
        if (updatedCategories.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.productCategories,
            updatedCategories.map(_mapCategory).toList(),
          );
        }
        if (updatedProducts.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.products,
            updatedProducts.map((p) => _mapProduct(p)).toList(),
          );
        }
        if (updatedProductItems.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.productItems,
            updatedProductItems.map(_mapProductItem).toList(),
          );
        }
        if (updatedVariantGroups.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.variantGroups,
            updatedVariantGroups.map(_mapVariantGroup).toList(),
          );
        }
        if (updatedVariantGroupOptions.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.variantGroupOptions,
            updatedVariantGroupOptions.map(_mapVariantGroupOption).toList(),
          );
        }
        if (updatedProductItemVarOpts.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.productItemVariantGroupOptions,
            updatedProductItemVarOpts.map(_mapProductItemVarOpt).toList(),
          );
        }
        if (updatedModifierGroups.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.modifierGroups,
            updatedModifierGroups.map(_mapModifierGroup).toList(),
          );
        }
        if (updatedModifierOptions.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.modifierOptions,
            updatedModifierOptions.map(_mapModifierOption).toList(),
          );
        }
        if (updatedProductModifierGroups.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.productModifierGroups,
            updatedProductModifierGroups.map(_mapProductModifierGroup).toList(),
          );
        }
        if (updatedPrices.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.productPrices,
            updatedPrices.map(_mapProductPrice).toList(),
          );
        }
        if (updatedPaymentMethods.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.paymentMethods,
            updatedPaymentMethods.map(_mapPaymentMethod).toList(),
          );
        }
        if (updatedPromos.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.promos,
            updatedPromos.map(_mapPromo).toList(),
          );
        }
        if (updatedCustomers.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.customers,
            updatedCustomers.map(_mapCustomer).toList(),
          );
        }
        if (updatedEmployees.isNotEmpty) {
          batch.insertAllOnConflictUpdate(
            _db.employees,
            updatedEmployees.map(_mapEmployee).toList(),
          );
        }
      });

      // 3. Option A: Upsert active inventory items & clean up inactive/untracked ones
      for (final pi in updatedProductItems) {
        final piId = pi['id']?.toString();
        final piTrackInventory = _toBool(pi['track_inventory']);
        final invRaw = pi['inventory_item'];
        if (invRaw is Map) {
          final invMap = Map<String, dynamic>.from(invRaw);
          final invId = invMap['id']?.toString();
          if (invId != null && invId.isNotEmpty) {
            final invIsActive = _toBool(
              invMap['is_active'],
              defaultValue: true,
            );
            if (!piTrackInventory || !invIsActive) {
              await _deactivateOrDeleteInventoryInTx(invId);
            } else {
              final existing = await (_db.select(_db.inventories)
                    ..where((t) => t.id.equals(invId))
                    ..limit(1))
                  .getSingleOrNull();
              final resolvedName = _firstNonEmpty([
                invMap['name']?.toString(),
                existing?.name,
                pi['name']?.toString(),
              ]);
              final resolvedSku = _firstNonEmptyNullable([
                invMap['sku']?.toString(),
                existing?.sku,
                pi['sku']?.toString(),
              ]);
              final resolvedBarcode = _firstNonEmptyNullable([
                invMap['barcode']?.toString(),
                existing?.barcode,
                pi['barcode']?.toString(),
              ]);
              final resolvedUnit = _firstNonEmpty([
                invMap['unit']?.toString(),
                existing?.unit,
                pi['unit']?.toString(),
                'Pcs',
              ]);

              await _db
                  .into(_db.inventories)
                  .insertOnConflictUpdate(
                    InventoriesCompanion(
                      id: Value(invId),
                      productId: Value(
                        (invMap['product_id'] ??
                                pi['product_id'] ??
                                existing?.productId ??
                                '')
                            .toString(),
                      ),
                      productItemId: Value(
                        (invMap['product_item_id'] ??
                                piId ??
                                existing?.productItemId)
                            ?.toString(),
                      ),
                      name: Value(resolvedName),
                      sku: Value(resolvedSku),
                      barcode: Value(resolvedBarcode),
                      trackInventory: const Value(true),
                      isActive: const Value(true),
                      stock: Value(existing?.stock ?? 0.0),
                      unit: Value(resolvedUnit),
                    ),
                  );
            }
          }
        } else if (!piTrackInventory && piId != null && piId.isNotEmpty) {
          final itemInvs = await (_db.select(_db.inventories)
                ..where((t) => t.productItemId.equals(piId)))
              .get();
          for (final inv in itemInvs) {
            await _deactivateOrDeleteInventoryInTx(inv.id);
          }
        }
      }

      for (final p in updatedProducts) {
        final pid = p['id']?.toString();
        final hasVariants = _toBool(p['has_variant'] ?? p['has_variants']);
        final trackInv = _toBool(p['track_inventory']);
        if (pid != null && pid.isNotEmpty && !hasVariants && !trackInv) {
          final prodInvs = await (_db.select(_db.inventories)
                ..where((t) => t.productId.equals(pid)))
              .get();
          for (final inv in prodInvs) {
            await _deactivateOrDeleteInventoryInTx(inv.id);
          }
        }
      }

      // 4. Authoritative server stock balances (NEVER clobbers local_stock_reservations!)
      for (final b in updatedBalances) {
        final invId = b['inventory_item_id']?.toString();
        if (invId == null || invId.isEmpty) continue;
        final stock = _toDouble(b['current_stock']);
        await (_db.update(_db.inventories)..where((t) => t.id.equals(invId)))
            .write(
              InventoriesCompanion(
                stock: Value(stock),
                minimumStock: b.containsKey('minimum_stock')
                    ? Value(_toDouble(b['minimum_stock']))
                    : const Value.absent(),
                averageCost: b.containsKey('average_cost')
                    ? Value(_toDouble(b['average_cost']))
                    : const Value.absent(),
                lastPurchaseCost: b.containsKey('last_purchase_cost')
                    ? Value(
                        b['last_purchase_cost'] != null
                            ? _toDouble(b['last_purchase_cost'])
                            : null,
                      )
                    : const Value.absent(),
                lastPurchasedAt: b.containsKey('last_purchased_at')
                    ? Value(_toDateTime(b['last_purchased_at']))
                    : const Value.absent(),
                totalValue: b.containsKey('total_value')
                    ? Value(
                        b['total_value'] != null
                            ? _toDouble(b['total_value'])
                            : null,
                      )
                    : const Value.absent(),
              ),
            );
      }

      // 5. Device shift deltas (e.g. Backoffice force close) & active shift recovery
      if (updatedShifts.isNotEmpty) {
        await _applyUpdatedShiftsInTx(updatedShifts);
      }
      if (changes['active_shift'] != null ||
          changes['last_closed_shift'] != null) {
        await _applyShiftRecoveryInTx(
          activeShiftRaw: changes['active_shift'],
          lastClosedShiftRaw: changes['last_closed_shift'],
        );
      }
    });

    await _persistDeviceMetadata(changes['device']);

    final parts = <String>[];
    if (updatedBalances.isNotEmpty) parts.add('${updatedBalances.length} stok');
    if (updatedProducts.isNotEmpty) parts.add('${updatedProducts.length} produk');
    if (updatedPrices.isNotEmpty) parts.add('${updatedPrices.length} harga');
    if (updatedCategories.isNotEmpty) parts.add('${updatedCategories.length} kategori');
    if (updatedEmployees.isNotEmpty) parts.add('${updatedEmployees.length} kasir');
    if (updatedShifts.isNotEmpty) parts.add('${updatedShifts.length} shift');
    if (changes['active_shift'] is Map) parts.add('shift pulih');
    if (deletedProductIds.isNotEmpty || deletedProductItemIds.isNotEmpty) {
      parts.add('${deletedProductIds.length + deletedProductItemIds.length} dihapus');
    }

    return parts.isEmpty ? 'Delta: tidak ada perubahan' : 'Delta: ${parts.join(', ')}';
  }

  Future<void> _persistDeviceMetadata(dynamic deviceRaw) async {
    if (deviceRaw is! Map || deviceRaw['id'] == null) return;
    await secureStorage?.saveOutletDeviceInfo(
      id: deviceRaw['id'].toString(),
      name: (deviceRaw['device_name'] ?? deviceRaw['name'])?.toString(),
    );
  }

  Future<void> _applyUpdatedShiftsInTx(List<Map<String, dynamic>> shiftsList) async {
    for (final sMap in shiftsList) {
      final shiftId = sMap['id']?.toString();
      if (shiftId == null || shiftId.isEmpty) continue;
      if (await _outboxDao.hasPendingShiftOpsFor(shiftId)) continue;

      final existing = await (_db.select(_db.shifts)
            ..where((t) => t.id.equals(shiftId))
            ..limit(1))
          .getSingleOrNull();

      await _db.into(_db.shifts).insertOnConflictUpdate(
            _mapShift(sMap, existingShiftNumber: existing?.shiftNumber),
          );
    }
  }

  Future<void> _applyShiftRecoveryInTx({
    dynamic activeShiftRaw,
    dynamic lastClosedShiftRaw,
  }) async {
    // 1. Restore latest closed shift first so previous_shift_id / carry-over references stay warm
    if (lastClosedShiftRaw is Map) {
      final lastMap = Map<String, dynamic>.from(lastClosedShiftRaw);
      final lastId = lastMap['id']?.toString();
      if (lastId != null &&
          lastId.isNotEmpty &&
          !await _outboxDao.hasPendingShiftOpsFor(lastId)) {
        final existing = await (_db.select(_db.shifts)
              ..where((t) => t.id.equals(lastId))
              ..limit(1))
            .getSingleOrNull();
        await _db.into(_db.shifts).insertOnConflictUpdate(
              _mapShift(lastMap, existingShiftNumber: existing?.shiftNumber),
            );
      }
    }

    // 2. Restore device open shift + cash logs + full transaction graph
    if (activeShiftRaw is! Map) return;
    final activeMap = Map<String, dynamic>.from(activeShiftRaw);
    final shiftId = activeMap['id']?.toString();
    if (shiftId == null || shiftId.isEmpty) return;

    // Never reopen a shift that was closed offline on this device while waiting to push
    if (await _outboxDao.hasPendingCloseForShift(shiftId)) {
      return;
    }

    final existingShift = await (_db.select(_db.shifts)
          ..where((t) => t.id.equals(shiftId))
          ..limit(1))
        .getSingleOrNull();

    await _db.into(_db.shifts).insertOnConflictUpdate(
          _mapShift(activeMap, existingShiftNumber: existingShift?.shiftNumber),
        );

    final cashLogs = _asMapList(activeMap['cash_logs']);
    for (final logMap in cashLogs) {
      final logId = logMap['id']?.toString();
      if (logId == null || logId.isEmpty) continue;

      final existingLog = await (_db.select(_db.shiftCashLogs)
            ..where((t) => t.id.equals(logId))
            ..limit(1))
          .getSingleOrNull();
      if (existingLog != null && existingLog.isOffline) continue;

      await _db.into(_db.shiftCashLogs).insertOnConflictUpdate(
            ShiftCashLogsCompanion(
              id: Value(logId),
              shiftId: Value(shiftId),
              userId: Value(logMap['user_id']?.toString()),
              type: Value(logMap['type']?.toString() ?? 'cash_in'),
              amount: Value(_toDouble(logMap['amount'])),
              note: Value(
                (logMap['note'] ?? logMap['description'])?.toString(),
              ),
              createdAt: Value(
                _toDateTime(logMap['created_at']) ?? DateTime.now(),
              ),
              isOffline: const Value(false),
            ),
          );
    }

    final recoveredTxs = _asMapList(activeMap['transactions']);
    if (recoveredTxs.isEmpty) return;

    final knownPmIds = (await _db.select(_db.paymentMethods).get())
        .map((e) => e.id)
        .toSet();
    final knownPromoIds = (await _db.select(_db.promos).get())
        .map((e) => e.id)
        .toSet();

    for (final txMap in recoveredTxs) {
      final txId = txMap['id']?.toString();
      if (txId == null || txId.isEmpty) continue;

      final existingTx = await (_db.select(_db.transactions)
            ..where((t) => t.id.equals(txId))
            ..limit(1))
          .getSingleOrNull();
      // Preserve unsynced local mutations (e.g. local void waiting in outbox)
      if (existingTx != null && existingTx.syncStatus != 'synced') {
        continue;
      }

      // Clear any stale child records before idempotent re-insert
      final existingItems = await (_db.select(_db.transactionItems)
            ..where((t) => t.transactionId.equals(txId)))
          .get();
      if (existingItems.isNotEmpty) {
        await (_db.delete(_db.transactionItemModifiers)
              ..where(
                (t) => t.transactionItemId.isIn(
                  existingItems.map((e) => e.id).toList(),
                ),
              ))
            .go();
      }
      await (_db.delete(_db.transactionItems)
            ..where((t) => t.transactionId.equals(txId)))
          .go();
      await (_db.delete(_db.transactionPayments)
            ..where((t) => t.transactionId.equals(txId)))
          .go();
      await (_db.delete(_db.transactionPromos)
            ..where((t) => t.transactionId.equals(txId)))
          .go();

      await _db.into(_db.transactions).insertOnConflictUpdate(
            TransactionsCompanion(
              id: Value(txId),
              outletId: Value(
                (txMap['outlet_id'] ?? activeMap['outlet_id'])?.toString() ?? '',
              ),
              shiftId: Value(shiftId),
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
              subtotal: Value(_toDouble(txMap['subtotal'])),
              discountAmount: Value(_toDouble(txMap['discount_amount'])),
              discountType: Value(txMap['discount_type']?.toString()),
              discountValue: Value(
                txMap['discount_value'] != null
                    ? _toDouble(txMap['discount_value'])
                    : null,
              ),
              promoName: Value(txMap['promo_name']?.toString()),
              taxAmount: Value(_toDouble(txMap['tax_amount'])),
              serviceChargeAmount: Value(
                _toDouble(txMap['service_charge_amount']),
              ),
              shippingFee: Value(_toDouble(txMap['shipping_fee'])),
              total: Value(_toDouble(txMap['total'])),
              paymentStatus: Value(
                txMap['payment_status']?.toString() ?? 'paid',
              ),
              status: Value(txMap['status']?.toString() ?? 'completed'),
              notes: Value(txMap['notes']?.toString()),
              isOffline: const Value(false),
              offlineId: Value(txMap['offline_id']?.toString() ?? txId),
              syncStatus: const Value('synced'),
              createdAt: Value(
                _toDateTime(txMap['created_at']) ?? DateTime.now(),
              ),
              updatedAt: Value(_toDateTime(txMap['updated_at'])),
            ),
          );

      final items = _asMapList(txMap['items']);
      for (var i = 0; i < items.length; i++) {
        final itemMap = items[i];
        final itemId = itemMap['id']?.toString().isNotEmpty == true
            ? itemMap['id'].toString()
            : '${txId}_item_$i';

        final rawMeta = itemMap['metadata'];
        final encodedMeta = rawMeta == null
            ? null
            : (rawMeta is String ? rawMeta : jsonEncode(rawMeta));

        await _db.into(_db.transactionItems).insertOnConflictUpdate(
              TransactionItemsCompanion(
                id: Value(itemId),
                transactionId: Value(txId),
                productId: Value(itemMap['product_id']?.toString()),
                productItemId: Value(itemMap['product_item_id']?.toString()),
                inventoryItemId: Value(itemMap['inventory_item_id']?.toString()),
                variantGroupOptionId: Value(
                  itemMap['variant_group_option_id']?.toString(),
                ),
                productName: Value(
                  itemMap['product_name']?.toString() ?? 'Produk',
                ),
                price: Value(_toDouble(itemMap['price'])),
                qty: Value(_toDouble(itemMap['qty'])),
                discountType: Value(itemMap['discount_type']?.toString()),
                discountValue: Value(
                  itemMap['discount_value'] != null
                      ? _toDouble(itemMap['discount_value'])
                      : null,
                ),
                discountAmount: Value(_toDouble(itemMap['discount_amount'])),
                promoName: Value(itemMap['promo_name']?.toString()),
                subtotal: Value(_toDouble(itemMap['subtotal'])),
                notes: Value(itemMap['notes']?.toString()),
                metadata: Value(encodedMeta),
                createdAt: Value(
                  _toDateTime(itemMap['created_at']) ?? DateTime.now(),
                ),
              ),
            );

        final mods = _asMapList(itemMap['modifiers']);
        for (var mIdx = 0; mIdx < mods.length; mIdx++) {
          final modMap = mods[mIdx];
          final modId = modMap['id']?.toString().isNotEmpty == true
              ? modMap['id'].toString()
              : '${itemId}_mod_$mIdx';
          await _db.into(_db.transactionItemModifiers).insertOnConflictUpdate(
                TransactionItemModifiersCompanion(
                  id: Value(modId),
                  transactionItemId: Value(itemId),
                  modifierOptionId: Value(
                    modMap['modifier_option_id']?.toString(),
                  ),
                  modifierName: Value(
                    modMap['modifier_name']?.toString() ?? 'Modifier',
                  ),
                  price: Value(_toDouble(modMap['price'])),
                  qty: Value(
                    modMap['qty'] != null ? _toDouble(modMap['qty']) : 1.0,
                  ),
                ),
              );
        }
      }

      final payments = _asMapList(txMap['payments']);
      for (var pIdx = 0; pIdx < payments.length; pIdx++) {
        final payMap = payments[pIdx];
        final payId = payMap['id']?.toString().isNotEmpty == true
            ? payMap['id'].toString()
            : '${txId}_pay_$pIdx';
        final rawPmId = payMap['payment_method_id']?.toString();
        final resolvedPmId =
            (rawPmId != null && knownPmIds.contains(rawPmId)) ? rawPmId : null;

        await _db.into(_db.transactionPayments).insertOnConflictUpdate(
              TransactionPaymentsCompanion(
                id: Value(payId),
                transactionId: Value(txId),
                paymentMethodId: Value(resolvedPmId),
                amount: Value(_toDouble(payMap['amount'])),
                changeAmount: Value(_toDouble(payMap['change_amount'])),
                paymentReference: Value(payMap['payment_reference']?.toString()),
                paidAt: Value(_toDateTime(payMap['paid_at']) ?? DateTime.now()),
              ),
            );
      }

      final promos = _asMapList(txMap['promos']);
      for (var prIdx = 0; prIdx < promos.length; prIdx++) {
        final promoMap = promos[prIdx];
        final rowId = promoMap['id']?.toString().isNotEmpty == true
            ? promoMap['id'].toString()
            : '${txId}_promo_$prIdx';
        final rawPromoId = promoMap['promo_id']?.toString();
        final resolvedPromoId =
            (rawPromoId != null && knownPromoIds.contains(rawPromoId))
                ? rawPromoId
                : null;

        await _db.into(_db.transactionPromos).insertOnConflictUpdate(
              TransactionPromosCompanion(
                id: Value(rowId),
                transactionId: Value(txId),
                promoId: Value(resolvedPromoId),
                promoName: Value(promoMap['promo_name']?.toString() ?? 'Promo'),
                promoCode: Value(promoMap['promo_code']?.toString()),
                discountType: Value(
                  promoMap['discount_type']?.toString() ?? 'fixed',
                ),
                discountValue: Value(_toDouble(promoMap['discount_value'])),
                discountAmount: Value(_toDouble(promoMap['discount_amount'])),
                createdAt: Value(
                  _toDateTime(promoMap['created_at']) ?? DateTime.now(),
                ),
              ),
            );
      }
    }
  }

  ShiftsCompanion _mapShift(
    Map<String, dynamic> m, {
    int? existingShiftNumber,
  }) => ShiftsCompanion(
    id: Value(m['id'].toString()),
    outletId: Value(m['outlet_id']?.toString() ?? ''),
    outletDeviceId: Value(m['outlet_device_id']?.toString()),
    outletDeviceName: Value(m['outlet_device_name']?.toString()),
    userId: Value(m['user_id']?.toString() ?? ''),
    closedBy: Value(m['closed_by']?.toString()),
    previousShiftId: Value(m['previous_shift_id']?.toString()),
    shiftNumber: Value(existingShiftNumber ?? _parseShiftNumber(m['shift_number'])),
    openingCash: Value(_toDouble(m['opening_cash'])),
    expectedOpeningCash: Value(
      m['expected_opening_cash'] != null
          ? _toDouble(m['expected_opening_cash'])
          : null,
    ),
    openingDiscrepancy: Value(_toDouble(m['opening_discrepancy'])),
    closingCash: Value(
      m['closing_cash'] != null ? _toDouble(m['closing_cash']) : null,
    ),
    retainedCash: Value(_toDouble(m['retained_cash'])),
    depositedCash: Value(_toDouble(m['deposited_cash'])),
    expectedCash: Value(
      m['expected_cash'] != null ? _toDouble(m['expected_cash']) : null,
    ),
    totalSales: Value(
      m['total_sales'] != null ? _toDouble(m['total_sales']) : null,
    ),
    status: Value(m['status']?.toString() ?? 'open'),
    openingNote: Value(m['opening_note']?.toString()),
    closingNote: Value(m['closing_note']?.toString()),
    openedAt: Value(_toDateTime(m['opened_at']) ?? DateTime.now()),
    closedAt: Value(_toDateTime(m['closed_at'])),
    isOffline: const Value(false),
  );

  int _parseShiftNumber(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    final str = raw?.toString().trim() ?? '';
    final direct = int.tryParse(str);
    if (direct != null) return direct;
    final match = RegExp(r'(\d+)$').firstMatch(str);
    if (match != null) {
      return int.tryParse(match.group(1)!) ?? 1;
    }
    return 1;
  }

  // --- Mappers ---

  ProductCategoriesCompanion _mapCategory(Map<String, dynamic> m) =>
      ProductCategoriesCompanion(
        id: Value(m['id'].toString()),
        name: Value(m['name']?.toString() ?? ''),
        parentId: Value(m['parent_id']?.toString()),
        sortOrder: Value((m['sort_order'] as num?)?.toInt() ?? 0),
      );

  ProductsCompanion _mapProduct(
    Map<String, dynamic> m, {
    bool? outletAvailability,
    double? fallbackPrice,
  }) {
    final isShow = _toBool(m['is_show'], defaultValue: true);
    final isAvail = isShow &&
        (outletAvailability ?? _toBool(m['is_available'], defaultValue: true));
    final rawPrice = m['price'] != null ? _toDouble(m['price']) : (fallbackPrice ?? 0.0);

    return ProductsCompanion(
      id: Value(m['id'].toString()),
      name: Value(m['name']?.toString() ?? ''),
      categoryId: Value(
        (m['product_category_id'] ?? m['category_id'])?.toString(),
      ),
      sku: Value((m['sku'] ?? m['code'])?.toString()),
      barcode: Value(m['barcode']?.toString()),
      price: Value(rawPrice),
      isAvailable: Value(isAvail),
      productType: Value(m['product_type']?.toString() ?? 'basic'),
      unit: Value(m['unit']?.toString() ?? 'Pcs'),
      hasVariants: Value(_toBool(m['has_variant'] ?? m['has_variants'])),
      hasModifiers: Value(_toBool(m['has_modifier'] ?? m['has_modifiers'])),
      hasRecipe: Value(_toBool(m['has_recipe'])),
      trackInventory: Value(_toBool(m['track_inventory'])),
    );
  }

  ProductItemsCompanion _mapProductItem(Map<String, dynamic> m) =>
      ProductItemsCompanion(
        id: Value(m['id'].toString()),
        productId: Value(m['product_id'].toString()),
        name: Value(m['name']?.toString() ?? ''),
        variantCombination: Value(m['variant_combination']?.toString()),
        sku: Value(m['sku']?.toString()),
        barcode: Value(m['barcode']?.toString()),
        trackInventory: Value(_toBool(m['track_inventory'])),
        isActive: Value(_toBool(m['is_active'], defaultValue: true)),
        unit: Value(m['unit']?.toString() ?? 'Pcs'),
      );

  VariantGroupsCompanion _mapVariantGroup(Map<String, dynamic> m) =>
      VariantGroupsCompanion(
        id: Value(m['id'].toString()),
        productId: Value(m['product_id'].toString()),
        name: Value(m['name']?.toString() ?? ''),
      );

  VariantGroupOptionsCompanion _mapVariantGroupOption(Map<String, dynamic> m) =>
      VariantGroupOptionsCompanion(
        id: Value(m['id'].toString()),
        variantGroupId: Value(m['variant_group_id'].toString()),
        name: Value(m['name']?.toString() ?? ''),
      );

  ProductItemVariantGroupOptionsCompanion _mapProductItemVarOpt(
    Map<String, dynamic> m,
  ) => ProductItemVariantGroupOptionsCompanion(
    productItemId: Value(m['product_item_id'].toString()),
    variantGroupOptionId: Value(m['variant_group_option_id'].toString()),
  );

  InventoryItemVariantGroupOptionsCompanion _mapInvItemVarOpt(
    Map<String, dynamic> m,
  ) => InventoryItemVariantGroupOptionsCompanion(
    inventoryItemId: Value(m['inventory_item_id'].toString()),
    variantGroupOptionId: Value(m['variant_group_option_id'].toString()),
  );

  ModifierGroupsCompanion _mapModifierGroup(Map<String, dynamic> m) =>
      ModifierGroupsCompanion(
        id: Value(m['id'].toString()),
        name: Value(m['name']?.toString() ?? ''),
        type: Value((m['type'] ?? m['selection_type'])?.toString()),
        minSelected: Value(
          ((m['min_selected'] ??
                      (_toBool(m['is_required']) ? 1 : 0)) as num?)
                  ?.toInt() ??
              0,
        ),
        maxSelected: Value(
          ((m['max_selected'] ?? m['max_select']) as num?)?.toInt() ?? 0,
        ),
      );

  ProductModifierGroupsCompanion _mapProductModifierGroup(
    Map<String, dynamic> m,
  ) => ProductModifierGroupsCompanion(
    productId: Value(m['product_id'].toString()),
    modifierGroupId: Value(m['modifier_group_id'].toString()),
  );

  ModifierOptionsCompanion _mapModifierOption(Map<String, dynamic> m) =>
      ModifierOptionsCompanion(
        id: Value(m['id'].toString()),
        modifierGroupId: Value(m['modifier_group_id'].toString()),
        name: Value(m['name']?.toString() ?? ''),
        price: Value(_toDouble(m['price'] ?? m['additional_price'])),
      );

  ProductPricesCompanion _mapProductPrice(Map<String, dynamic> m) =>
      ProductPricesCompanion(
        id: Value(m['id'].toString()),
        productId: Value(m['product_id'].toString()),
        productItemId: Value(m['product_item_id']?.toString()),
        inventoryItemId: Value(m['inventory_item_id']?.toString()),
        amount: Value(_toDouble(m['amount'])),
      );

  InventoriesCompanion _mapInventory(
    Map<String, dynamic> m, {
    required double stock,
    double? minimumStock,
    double? averageCost,
    double? lastPurchaseCost,
    DateTime? lastPurchasedAt,
    double? totalValue,
    String? itemType,
    String? categoryName,
    String? fallbackProductId,
    String? fallbackProductItemId,
  }) => InventoriesCompanion(
    id: Value(m['id'].toString()),
    productId: Value((m['product_id'] ?? fallbackProductId ?? '').toString()),
    productItemId: Value(
      (m['product_item_id'] ?? fallbackProductItemId)?.toString(),
    ),
    name: Value(m['name']?.toString() ?? ''),
    sku: Value(m['sku']?.toString()),
    barcode: Value(m['barcode']?.toString()),
    trackInventory: Value(_toBool(m['track_inventory'], defaultValue: true)),
    isActive: Value(_toBool(m['is_active'], defaultValue: true)),
    stock: Value(stock),
    minimumStock: Value(minimumStock ?? _toDouble(m['minimum_stock'])),
    averageCost: Value(averageCost ?? _toDouble(m['average_cost'])),
    lastPurchaseCost: Value(
      lastPurchaseCost ??
          (m['last_purchase_cost'] != null
              ? _toDouble(m['last_purchase_cost'])
              : null),
    ),
    lastPurchasedAt: Value(
      lastPurchasedAt ?? _toDateTime(m['last_purchased_at']),
    ),
    totalValue: Value(
      totalValue ??
          (m['total_value'] != null ? _toDouble(m['total_value']) : null),
    ),
    itemType: Value(
      (itemType ?? m['item_type'])?.toString().isNotEmpty == true
          ? (itemType ?? m['item_type']).toString()
          : 'variant_sku',
    ),
    categoryName: Value(categoryName ?? m['category_name']?.toString()),
    unit: Value(m['unit']?.toString() ?? 'Pcs'),
  );

  PaymentMethodsCompanion _mapPaymentMethod(Map<String, dynamic> m) =>
      PaymentMethodsCompanion(
        id: Value(m['id'].toString()),
        name: Value(m['name']?.toString() ?? ''),
        type: Value(m['type']?.toString() ?? 'custom'),
        provider: Value(m['provider']?.toString()),
        accountNumber: Value(m['account_number']?.toString()),
        accountName: Value(m['account_name']?.toString()),
        referencePolicy: Value(m['reference_policy']?.toString() ?? 'optional'),
        openCashDrawer: Value(_toBool(m['open_cash_drawer'])),
        instructions: Value(m['instructions']?.toString()),
        qrImageUrl: Value(m['qr_image_url']?.toString()),
        isSystem: Value(_toBool(m['is_system'])),
        isActive: Value(_toBool(m['is_active'], defaultValue: true)),
      );

  EmployeesCompanion _mapEmployee(Map<String, dynamic> m) {
    final perms = m['permissions'];
    final permsStr = perms is String
        ? perms
        : (perms != null ? jsonEncode(perms) : null);
    return EmployeesCompanion(
      id: Value(m['id'].toString()),
      name: Value(m['name']?.toString() ?? ''),
      email: Value(m['email']?.toString()),
      pin: Value(m['pin']?.toString()),
      photo: Value(m['photo']?.toString()),
      role: Value(m['role']?.toString()),
      permissions: Value(permsStr),
      isRootUser: Value(_toBool(m['is_root_user'])),
      isOwner: Value(_toBool(m['is_owner'])),
    );
  }

  PromosCompanion _mapPromo(Map<String, dynamic> m) => PromosCompanion(
    id: Value(m['id'].toString()),
    name: Value(m['name']?.toString() ?? ''),
    description: Value(m['description']?.toString()),
    promoType: Value(m['promo_type']?.toString() ?? 'fixed'),
    targetType: Value(m['target_type']?.toString() ?? 'bill'),
    discountValue: Value(_toDouble(m['discount_value'])),
    maxDiscount: Value(
      m['max_discount'] != null ? _toDouble(m['max_discount']) : null,
    ),
    appliesToAllOutlets: Value(
      _toBool(m['applies_to_all_outlets'], defaultValue: true),
    ),
    status: Value(m['status']?.toString() ?? 'active'),
    startDate: Value(_toDateTime(m['start_date'])),
    endDate: Value(_toDateTime(m['end_date'])),
  );

  CustomersCompanion _mapCustomer(Map<String, dynamic> m) => CustomersCompanion(
    id: Value(m['id'].toString()),
    name: Value(m['name']?.toString() ?? ''),
    phone: Value(m['phone']?.toString()),
    email: Value(m['email']?.toString()),
    code: Value(m['code']?.toString()),
  );

  // --- Helpers ---

  Future<void> _deactivateOrDeleteInventoryInTx(String invId) async {
    await (_db.delete(_db.inventoryItemVariantGroupOptions)
          ..where((t) => t.inventoryItemId.equals(invId)))
        .go();
    await (_db.delete(_db.productPrices)
          ..where((t) => t.inventoryItemId.equals(invId)))
        .go();

    final hasReservation = await (_db.select(_db.localStockReservations)
          ..where((t) => t.inventoryItemId.equals(invId))
          ..limit(1))
        .getSingleOrNull();

    if (hasReservation != null) {
      await (_db.update(_db.inventories)..where((t) => t.id.equals(invId)))
          .write(
            const InventoriesCompanion(
              isActive: Value(false),
              trackInventory: Value(false),
            ),
          );
    } else {
      await (_db.delete(_db.inventories)..where((t) => t.id.equals(invId))).go();
    }
  }

  String _firstNonEmpty(List<String?> candidates) {
    for (final c in candidates) {
      if (c != null && c.trim().isNotEmpty) return c;
    }
    return '';
  }

  String? _firstNonEmptyNullable(List<String?> candidates) {
    for (final c in candidates) {
      if (c != null && c.trim().isNotEmpty) return c;
    }
    return null;
  }

  List<Map<String, dynamic>> _asMapList(dynamic raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  List<String> _asStringList(dynamic raw) {
    if (raw is! List) return const [];
    return raw.map((e) => e.toString()).where((s) => s.isNotEmpty).toList();
  }

  bool _toBool(dynamic v, {bool defaultValue = false}) {
    if (v == null) return defaultValue;
    if (v is bool) return v;
    if (v is num) return v != 0;
    final s = v.toString().toLowerCase().trim();
    if (s == 'true' || s == '1') return true;
    if (s == 'false' || s == '0') return false;
    return defaultValue;
  }

  double _toDouble(dynamic v) {
    if (v == null) return 0.0;
    if (v is num) return v.toDouble();
    return double.tryParse(v.toString()) ?? 0.0;
  }

  DateTime? _toDateTime(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }

  String _formatDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError ||
        e.error is SocketException) {
      return 'Tidak dapat terhubung ke server (offline/timeout).';
    }
    final statusCode = e.response?.statusCode;
    final serverMsg = e.response?.data is Map
        ? e.response?.data['message']?.toString()
        : null;
    return serverMsg ?? 'HTTP ${statusCode ?? 'Error'}: ${e.message ?? 'Gagal pull'}';
  }
}
