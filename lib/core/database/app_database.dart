import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'package:sollu_pos_client/core/database/tables/document_draft_tables.dart';
import 'package:sollu_pos_client/core/database/tables/inventory_adjustment_tables.dart';
import 'package:sollu_pos_client/core/database/tables/inventory_conversion_tables.dart';
import 'package:sollu_pos_client/core/database/tables/inventory_transfer_tables.dart';
import 'package:sollu_pos_client/core/database/tables/master_data_tables.dart';
import 'package:sollu_pos_client/core/database/tables/sync_tables.dart';
import 'package:sollu_pos_client/core/database/tables/transaction_tables.dart';

import 'package:flutter/foundation.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [
    Products,
    ProductCategories,
    VariantGroups,
    VariantGroupOptions,
    ProductItems,
    ProductItemVariantGroupOptions,
    InventoryItemVariantGroupOptions,
    ModifierGroups,
    ProductModifierGroups,
    ModifierOptions,
    ProductPrices,
    Inventories,
    PaymentMethods,
    Shifts,
    ShiftCashLogs,
    Transactions,
    TransactionItems,
    TransactionItemModifiers,
    TransactionPayments,
    TransactionPromos,
    Employees,
    Promos,
    Customers,
    HeldTransactions,
    SyncOutbox,
    LocalStockReservations,
    SyncStates,
    SyncActivityLogs,
    StockAdjustments,
    StockAdjustmentItems,
    StockConversions,
    StockConversionItems,
    StockConversionLines,
    StockTransfers,
    StockTransferItems,
    DocumentDrafts,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());
  AppDatabase.forTesting(super.executor);

  @override
  int get schemaVersion => 26;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (m) async {
        await m.createAll();
      },
      onUpgrade: (m, from, to) async {
        if (from < 2) {
          await m.addColumn(productCategories, productCategories.sortOrder);
        }
        if (from < 3) {
          await customStatement('DROP TABLE IF EXISTS outlet_settings;');
        }
        if (from < 4) {
          await m.addColumn(employees, employees.permissions);
        }
        if (from < 5) {
          await m.addColumn(products, products.productType);
          await m.addColumn(products, products.unit);
          await m.addColumn(inventories, inventories.unit);
        }
        if (from < 6) {
          await m.addColumn(employees, employees.isRootUser);
        }
        if (from < 7) {
          await m.createTable(heldTransactions);
        }
        if (from < 8) {
          await m.addColumn(transactions, transactions.syncStatus);
          await m.addColumn(transactions, transactions.syncAttempts);
          await m.addColumn(transactions, transactions.lastSyncError);
          await m.addColumn(transactions, transactions.lastSyncAttemptAt);
        }
        if (from < 9) {
          await m.addColumn(transactions, transactions.type);
        }
        if (from < 10) {
          await m.createTable(productItems);
          await m.createTable(productItemVariantGroupOptions);
          await m.addColumn(products, products.hasVariants);
          await m.addColumn(products, products.hasModifiers);
          await m.addColumn(products, products.hasRecipe);
          await m.addColumn(products, products.trackInventory);
          await m.addColumn(inventories, inventories.productItemId);
          await m.addColumn(productPrices, productPrices.productItemId);
          await m.addColumn(transactionItems, transactionItems.productItemId);
        }
        if (from < 11) {
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_product_prices_product_id ON product_prices (product_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_product_prices_product_item_id ON product_prices (product_item_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_product_prices_inventory_item_id ON product_prices (inventory_item_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_inventories_product_id ON inventories (product_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_inventories_product_item_id ON inventories (product_item_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_variant_groups_product_id ON variant_groups (product_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_product_modifier_groups_product_id ON product_modifier_groups (product_id);',
          );
        }
        if (from < 12 && to >= 12) {
          final tableCheck = await customSelect(
            "SELECT count(*) as cnt FROM sqlite_master WHERE type='table' AND name='payment_methods'",
          ).getSingle();
          if (tableCheck.read<int>('cnt') > 0) {
            await m.addColumn(paymentMethods, paymentMethods.provider);
            await m.addColumn(paymentMethods, paymentMethods.accountNumber);
            await m.addColumn(paymentMethods, paymentMethods.accountName);
            await m.addColumn(paymentMethods, paymentMethods.referencePolicy);
            await m.addColumn(paymentMethods, paymentMethods.openCashDrawer);
            await m.addColumn(paymentMethods, paymentMethods.instructions);
            await m.addColumn(paymentMethods, paymentMethods.qrImageUrl);
            await m.addColumn(paymentMethods, paymentMethods.isSystem);
          } else {
            await m.createTable(paymentMethods);
          }
        }
        if (from < 13 && to >= 13) {
          final tableCheck = await customSelect(
            "SELECT count(*) as cnt FROM sqlite_master WHERE type='table' AND name='transaction_items'",
          ).getSingle();
          if (tableCheck.read<int>('cnt') > 0) {
            await m.addColumn(transactionItems, transactionItems.metadata);
          }
        }
        if (from < 14 && to >= 14) {
          final columns = await customSelect(
            "PRAGMA table_info('product_items')",
          ).get();
          final hasSellable = columns.any(
            (r) => r.read<String>('name') == 'sellable',
          );
          if (hasSellable) {
            await m.alterTable(TableMigration(productItems));
          }
        }
        if (from < 15 && to >= 15) {
          final shiftColumns = await customSelect(
            "PRAGMA table_info('shifts')",
          ).get();
          final existingNames = shiftColumns
              .map((r) => r.read<String>('name'))
              .toSet();
          if (!existingNames.contains('previous_shift_id')) {
            await m.addColumn(shifts, shifts.previousShiftId);
          }
          if (!existingNames.contains('expected_opening_cash')) {
            await m.addColumn(shifts, shifts.expectedOpeningCash);
          }
          if (!existingNames.contains('opening_discrepancy')) {
            await m.addColumn(shifts, shifts.openingDiscrepancy);
          }
          if (!existingNames.contains('retained_cash')) {
            await m.addColumn(shifts, shifts.retainedCash);
          }
          if (!existingNames.contains('deposited_cash')) {
            await m.addColumn(shifts, shifts.depositedCash);
          }
          if (!existingNames.contains('opening_note')) {
            await m.addColumn(shifts, shifts.openingNote);
          }
          if (!existingNames.contains('closing_note')) {
            await m.addColumn(shifts, shifts.closingNote);
          }
        }
        if (from < 16 && to >= 16) {
          await m.createTable(syncOutbox);
          await m.createTable(localStockReservations);
          await m.createTable(syncStates);
          await m.createTable(syncActivityLogs);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_sync_outbox_status_seq ON sync_outbox (status, sequence);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_sync_outbox_entity ON sync_outbox (entity_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_lsr_inventory_item ON local_stock_reservations (inventory_item_id);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_lsr_outbox_key ON local_stock_reservations (outbox_key);',
          );
        }
        if (from < 17 && to >= 17) {
          final cols = await customSelect("PRAGMA table_info('shifts')").get();
          final existingColumns = cols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!existingColumns.contains('outlet_device_id')) {
            await m.addColumn(shifts, shifts.outletDeviceId);
          }
          if (!existingColumns.contains('outlet_device_name')) {
            await m.addColumn(shifts, shifts.outletDeviceName);
          }
          if (!existingColumns.contains('closed_by')) {
            await m.addColumn(shifts, shifts.closedBy);
          }
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_shifts_status_opened_at ON shifts (status, opened_at);',
          );
        }
        if (from < 18 && to >= 18) {
          final invCols = await customSelect(
            "PRAGMA table_info('inventories')",
          ).get();
          final invNames = invCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!invNames.contains('minimum_stock')) {
            await m.addColumn(inventories, inventories.minimumStock);
          }
          if (!invNames.contains('average_cost')) {
            await m.addColumn(inventories, inventories.averageCost);
          }

          final empCols = await customSelect(
            "PRAGMA table_info('employees')",
          ).get();
          final empNames = empCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!empNames.contains('is_owner')) {
            await m.addColumn(employees, employees.isOwner);
          }

          await m.createTable(stockAdjustments);
          await m.createTable(stockAdjustmentItems);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_stock_adj_status_created ON stock_adjustments (status, created_at);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_stock_adj_number ON stock_adjustments (adjustment_number);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_stock_adj_items_adj_id ON stock_adjustment_items (stock_adjustment_id);',
          );
        }
        if (from < 19) {
          await m.createTable(stockConversions);
          await m.createTable(stockConversionItems);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_stock_conv_status_created ON stock_conversions (status, created_at);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_stock_conv_number ON stock_conversions (conversion_number);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_stock_conv_items_conv_id ON stock_conversion_items (stock_conversion_id);',
          );
        }
        if (from < 20) {
          final convCols = await customSelect(
            "PRAGMA table_info('stock_conversions')",
          ).get();
          final convNames = convCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!convNames.contains('conversion_type')) {
            await m.addColumn(stockConversions, stockConversions.conversionType);
          }
          if (!convNames.contains('allocation_method')) {
            await m.addColumn(
              stockConversions,
              stockConversions.allocationMethod,
            );
          }
          if (!convNames.contains('template_id')) {
            await m.addColumn(stockConversions, stockConversions.templateId);
          }
          if (!convNames.contains('yield_percentage')) {
            await m.addColumn(
              stockConversions,
              stockConversions.yieldPercentage,
            );
          }

          await m.createTable(stockConversionLines);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_stock_conv_lines_conv_id ON stock_conversion_lines (stock_conversion_id);',
          );
        }
        if (from < 21) {
          await m.createTable(stockTransfers);
          await m.createTable(stockTransferItems);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_stock_tf_status_created ON stock_transfers (status, created_at);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_stock_tf_number ON stock_transfers (transfer_number);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_stock_tf_items_tf_id ON stock_transfer_items (stock_transfer_id);',
          );
        }
        if (from < 22 && to >= 22) {
          await m.createTable(documentDrafts);
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_doc_drafts_assigned_type_updated ON document_drafts (assigned_to, document_type, updated_at);',
          );
          await customStatement(
            'CREATE INDEX IF NOT EXISTS idx_doc_drafts_creator_assigned ON document_drafts (created_by, assigned_to);',
          );
        }
        if (from < 23) {
          final adjCols = await customSelect(
            "PRAGMA table_info('stock_adjustments')",
          ).get();
          final adjNames = adjCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!adjNames.contains('rejected_by')) {
            await m.addColumn(stockAdjustments, stockAdjustments.rejectedBy);
          }
          if (!adjNames.contains('rejecter_name')) {
            await m.addColumn(stockAdjustments, stockAdjustments.rejecterName);
          }
          if (!adjNames.contains('rejected_at')) {
            await m.addColumn(stockAdjustments, stockAdjustments.rejectedAt);
          }
          if (!adjNames.contains('rejection_reason')) {
            await m.addColumn(
              stockAdjustments,
              stockAdjustments.rejectionReason,
            );
          }

          final convCols = await customSelect(
            "PRAGMA table_info('stock_conversions')",
          ).get();
          final convNames = convCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!convNames.contains('rejected_by')) {
            await m.addColumn(stockConversions, stockConversions.rejectedBy);
          }
          if (!convNames.contains('rejecter_name')) {
            await m.addColumn(stockConversions, stockConversions.rejecterName);
          }
          if (!convNames.contains('rejected_at')) {
            await m.addColumn(stockConversions, stockConversions.rejectedAt);
          }
          if (!convNames.contains('rejection_reason')) {
            await m.addColumn(
              stockConversions,
              stockConversions.rejectionReason,
            );
          }
        }
        if (from < 24) {
          final txCols = await customSelect(
            "PRAGMA table_info('transactions')",
          ).get();
          final txNames = txCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!txNames.contains('cashier_id')) {
            await m.addColumn(transactions, transactions.cashierId);
          }
          if (!txNames.contains('cashier_name')) {
            await m.addColumn(transactions, transactions.cashierName);
          }

          final cashLogCols = await customSelect(
            "PRAGMA table_info('shift_cash_logs')",
          ).get();
          final cashLogNames = cashLogCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!cashLogNames.contains('user_id')) {
            await m.addColumn(shiftCashLogs, shiftCashLogs.userId);
          }

          // Backfill historical records from shift opener so legacy receipts/logs stay populated.
          await customStatement('''
            UPDATE transactions
            SET cashier_id = (SELECT user_id FROM shifts WHERE shifts.id = transactions.shift_id)
            WHERE cashier_id IS NULL AND shift_id IS NOT NULL;
          ''');
          await customStatement('''
            UPDATE transactions
            SET cashier_name = (SELECT name FROM employees WHERE employees.id = transactions.cashier_id)
            WHERE cashier_name IS NULL AND cashier_id IS NOT NULL;
          ''');
          await customStatement('''
            UPDATE shift_cash_logs
            SET user_id = (SELECT user_id FROM shifts WHERE shifts.id = shift_cash_logs.shift_id)
            WHERE user_id IS NULL;
          ''');
        }
        if (from < 25) {
          final outboxCols = await customSelect(
            "PRAGMA table_info('sync_outbox')",
          ).get();
          final outboxNames = outboxCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!outboxNames.contains('server_dead_letter_id')) {
            await m.addColumn(syncOutbox, syncOutbox.serverDeadLetterId);
          }
          if (!outboxNames.contains('last_trace_id')) {
            await m.addColumn(syncOutbox, syncOutbox.lastTraceId);
          }
          if (!outboxNames.contains('quarantined_at')) {
            await m.addColumn(syncOutbox, syncOutbox.quarantinedAt);
          }
          if (!outboxNames.contains('quarantine_note')) {
            await m.addColumn(syncOutbox, syncOutbox.quarantineNote);
          }

          final invCols = await customSelect(
            "PRAGMA table_info('inventories')",
          ).get();
          final invNames = invCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!invNames.contains('last_purchase_cost')) {
            await m.addColumn(inventories, inventories.lastPurchaseCost);
          }
          if (!invNames.contains('last_purchased_at')) {
            await m.addColumn(inventories, inventories.lastPurchasedAt);
          }
          if (!invNames.contains('total_value')) {
            await m.addColumn(inventories, inventories.totalValue);
          }
          if (!invNames.contains('item_type')) {
            await m.addColumn(inventories, inventories.itemType);
          }
          if (!invNames.contains('category_name')) {
            await m.addColumn(inventories, inventories.categoryName);
          }
        }
        if (from < 26) {
          final tfCols = await customSelect(
            "PRAGMA table_info('stock_transfers')",
          ).get();
          final tfNames = tfCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!tfNames.contains('initiation_type')) {
            await m.addColumn(stockTransfers, stockTransfers.initiationType);
          }

          final tfItemCols = await customSelect(
            "PRAGMA table_info('stock_transfer_items')",
          ).get();
          final tfItemNames = tfItemCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!tfItemNames.contains('qty_requested')) {
            await m.addColumn(
              stockTransferItems,
              stockTransferItems.qtyRequested,
            );
          }
          if (!tfItemNames.contains('fulfillment_note')) {
            await m.addColumn(
              stockTransferItems,
              stockTransferItems.fulfillmentNote,
            );
          }

          final convCols = await customSelect(
            "PRAGMA table_info('stock_conversions')",
          ).get();
          final convNames = convCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!convNames.contains('initiation_type')) {
            await m.addColumn(
              stockConversions,
              stockConversions.initiationType,
            );
          }

          final convItemCols = await customSelect(
            "PRAGMA table_info('stock_conversion_items')",
          ).get();
          final convItemNames = convItemCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!convItemNames.contains('requested_source_qty')) {
            await m.addColumn(
              stockConversionItems,
              stockConversionItems.requestedSourceQty,
            );
          }
          if (!convItemNames.contains('requested_target_qty')) {
            await m.addColumn(
              stockConversionItems,
              stockConversionItems.requestedTargetQty,
            );
          }
          if (!convItemNames.contains('fulfillment_note')) {
            await m.addColumn(
              stockConversionItems,
              stockConversionItems.fulfillmentNote,
            );
          }

          final convLineCols = await customSelect(
            "PRAGMA table_info('stock_conversion_lines')",
          ).get();
          final convLineNames = convLineCols
              .map((row) => row.read<String>('name'))
              .toSet();
          if (!convLineNames.contains('qty_requested')) {
            await m.addColumn(
              stockConversionLines,
              stockConversionLines.qtyRequested,
            );
          }
          if (!convLineNames.contains('fulfillment_note')) {
            await m.addColumn(
              stockConversionLines,
              stockConversionLines.fulfillmentNote,
            );
          }
        }
      },
    );
  }

  Future<void> clearAllData() async {
    await transaction(() async {
      for (final table in allTables) {
        await delete(table).go();
      }
    });
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    // Gunakan path_provider yang kompatibel untuk cross-platform (termasuk Windows)
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'sollu_pos.sqlite'));

    // Cetak path database
    debugPrint("LOKASI DATABASE: ${file.path}");

    // Gunakan logStatements: true jika perlu debug query di terminal
    return NativeDatabase.createInBackground(
      file,
      logStatements: false,
      setup: (database) {
        // Aktifkan WAL & busy_timeout agar read/write tidak saling mengunci (SQLITE_BUSY / code 5)
        database.execute('PRAGMA journal_mode = WAL;');
        database.execute('PRAGMA busy_timeout = 5000;');
        database.execute('PRAGMA synchronous = NORMAL;');
      },
    );
  });
}
