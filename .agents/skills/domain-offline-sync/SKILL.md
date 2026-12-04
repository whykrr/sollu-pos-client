---
name: domain-offline-sync
description: >-
  Zero-scan reference for Sollu POS Client Sync Engine V2 (Flutter + Drift v16).
  Covers Unified Transactional Outbox (sync_outbox), Effective Local Stock anti-drift
  (local_stock_reservations), Single-Mutex Push-First→Pull-Second SyncEngine,
  lightweight Reverb nudge (debounce + jitter), server-only cursor (sync_states),
  SyncStatusButton & SyncCenterDialog, and exact file map. Activate whenever working
  on POS sync, offline queue, stock drift, void offline, shift sync, or Reverb nudges.
---

# Domain Skill: Offline-First Sync Engine V2 (Sollu POS Client)

Panduan cepat (*zero-scan*) untuk sistem sinkronisasi terpusat pada **Sollu POS Client**.

## 1. Fast-Path File Map
| Komponen | Lokasi File |
| :--- | :--- |
| Tabel Drift v16 | `lib/core/database/tables/sync_tables.dart` (`SyncOutbox`, `LocalStockReservations`, `SyncStates`, `SyncActivityLogs`) |
| Registrasi & Migrasi DB | `lib/core/database/app_database.dart` (`schemaVersion => 16`) |
| Endpoint V2 | `lib/core/network/api_endpoints.dart` (`syncV2Push`, `syncV2Pull`) |
| Models State & Result | `lib/core/sync/models/sync_models.dart` |
| Outbox DAO & Backfill | `lib/core/sync/data/sync_outbox_dao.dart` |
| Push Executor (FIFO) | `lib/core/sync/data/sync_push_executor.dart` |
| Pull Executor (Full/Delta) | `lib/core/sync/data/sync_pull_executor.dart` |
| Single-Mutex Engine | `lib/core/sync/engine/sync_engine.dart` |
| Reverb Trigger Ringan | `lib/core/sync/engine/sync_reverb_trigger.dart` |
| Riverpod Providers | `lib/core/sync/providers/sync_providers.dart` |
| Tombol Fisik & Diagnostik | `lib/core/sync/presentation/sync_status_button.dart`, `sync_center_dialog.dart` |
| Effective Stock Queries | `lib/features/pos/data/pos_repository.dart` |
| Enqueue Tx & Void | `lib/features/pos/data/transaction_repository.dart` |
| Enqueue Shift & CashLog | `lib/features/shift/data/shift_repository.dart` |

## 2. Invarian Arsitektur Wajib
1. **Effective Local Stock (Anti-Drift):**
   - `inventories.stock` **HANYA** menyimpan saldo otoritatif dari server (`server_stock`).
   - Penjualan offline mencatat `LocalStockReservations(deltaQty: -qty)`; void offline mencatat `LocalStockReservations(deltaQty: +qty)`.
   - Semua query stok kasir & validasi checkout wajib memakai:
     `COALESCE(i.stock, 0.0) + COALESCE((SELECT SUM(delta_qty) FROM local_stock_reservations WHERE inventory_item_id = i.id), 0.0)`
   - Saat push V2 sukses (`applied`/`duplicate`), `SyncPushExecutor` dalam **1 transaksi SQLite atomik** menandai outbox `synced`, menghapus reservasi `outbox_key`, dan menulis `updated_inventory_balances` ke `inventories.stock`.
2. **Single Mutex & Strict Push-First → Pull-Second:**
   - Semua trigger (`manual`, `checkout`, `voidTx`, `shift`, `reverb`, `reconnect`, `heartbeat`, `fullResync`, `retry`) wajib lewat `syncEngineProvider`.
   - Trigger yang masuk saat engine sedang berjalan di-*coalesce* (`_pendingReplay`), bukan dijalankan paralel atau dibuang.
3. **Server-Only Cursor:**
   - `sync_states.server_cursor` **HANYA** ditulis dari `data['server_cursor']` respon server. Dilarang menulis `DateTime.now()` lokal.
4. **No Network I/O Inside SQLite Transaction:**
   - `OutletSettingsService.syncSettingsPayload()` (download logo) dipanggil **di luar** `_db.transaction(...)` pada `SyncPullExecutor`.
5. **Reverb Nudge Ringan Server:**
   - `SyncReverbTrigger` men-debounce nudge `pos.catalog.nudge` selama `2.5s + random(0..2s)` jitter dan men-coalesce `entities` agar tidak memicu *thundering herd*.
   - Fallback heartbeat berjalan tiap 8 menit dan otomatis dilewati jika Reverb terhubung & `pendingCount == 0`.
6. **UI Terpusat:**
   - Semua header/layar wajib memakai `SyncStatusButton` (1-klik `syncNow`, ketuk detail/tahan → `SyncCenterDialog`). Dilarang membuat tombol/logika sync manual terpisah.

## 3. Verifikasi Cepat
```bash
dart run build_runner build --delete-conflicting-outputs
flutter analyze lib/
flutter test test/core/sync/sync_engine_v2_test.dart
```
