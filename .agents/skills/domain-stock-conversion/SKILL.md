---
name: domain-stock-conversion
description: >-
  Zero-scan reference for Stock Conversion (Konversi Stok) on Sollu POS Client (Flutter + Drift v19).
  Covers 1:1 parity with Cloud Web, offline intra-outlet outbox vs online-only cross-outlet,
  Effective Local Stock reservations, Dual-Gate HPP & outlet access, PDF Berita Acara, and exact file map.
  Activate whenever working on lib/features/inventory_conversion/ or POS stock conversion sync.
---

# Domain Skill: Konversi Stok (Sollu POS Client)

Implementasi 1:1 modul Konversi Stok di POS Client (pengaturan tetap di Cloud Web, disinkronkan via `OutletSettingsService`).

## 1. Aturan Offline vs Online & Sinkronisasi
1. **Dalam 1 Outlet (Offline-First):**
   - Create/Update/Delete draf & Terapkan konversi dapat berjalan offline melalui `sync_outbox` (`stock_conversion.create`, `stock_conversion.update`, `stock_conversion.delete`).
   - Saat offline langsung selesai (`direct` tanpa SoD), repository mencatat `LocalStockReservations` (`-source_qty` pada sumber, `+target_qty` pada tujuan) agar `Effective Local Stock` langsung akurat tanpa menunggu sync.
2. **Lintas Outlet & Aksi Lanjutan (Online-Only):**
   - Pembuatan/penerimaan/approval/reject/void lintas outlet wajib online via `/v2/pos/stock-conversions/*` agar validasi katalog & stok antar-cabang otoritatif di server.
   - Daftar outlet tujuan (`/v2/pos/stock-conversions/outlets?actor_id=...`) menampilkan seluruh outlet aktif bisnis lain disertai flag `has_access`. User 1 outlet (`has_access: false`) tetap dapat membuat konversi lintas outlet, namun otomatis dipaksa ke mode `with_receipt` (`WaitingReceipt` $\rightarrow$ wajib diterima dari outlet tujuan). Void status `Completed` lintas outlet memerlukan `is_root_user` atau akses kedua outlet (via PIN supervisor bila lokal tidak berakses tujuan).
3. **Dual-Gate HPP & Supervisor PIN:**
   - Visibilitas HPP mengikuti policy `can_view_hpp` dari server (`show_hpp && inventory.view_cost`).
   - Approval/Reject/Void mendukung verifikasi PIN supervisor lokal/server saat SoD aktif.

## 2. Fast-Path File Map (`sollu-pos-client`)
| Komponen | Lokasi File |
| :--- | :--- |
| **Enums & Permissions** | `lib/core/enums/stock_conversion_enums.dart` (`InventoryConversionPermissions`, `StockConversionStatus`, `StockConversionMode`) |
| **Drift v19 Tables** | `lib/core/database/tables/inventory_conversion_tables.dart` (`StockConversions`, `StockConversionItems`), `lib/core/database/app_database.dart` |
| **Endpoints & Settings** | `lib/core/network/api_endpoints.dart`, `lib/features/settings/data/outlet_settings_service.dart`, `outlet_settings_provider.dart` |
| **Domain & Repo & PDF** | `lib/features/inventory_conversion/domain/stock_conversion_models.dart`, `data/stock_conversion_repository.dart`, `data/stock_conversion_pdf_service.dart` |
| **Providers & Screen** | `lib/features/inventory_conversion/presentation/providers/stock_conversion_providers.dart`, `pages/stock_conversions_screen.dart` |
| **Dialogs** | `lib/features/inventory_conversion/presentation/widgets/{conversion_form_dialog,conversion_detail_dialog,conversion_receive_dialog,conversion_item_picker_dialog,conversion_template_manager_dialog}.dart` |
| **Routing & Dashboard** | `lib/core/router/app_router.dart` (`/stock-conversions`), `lib/features/dashboard/presentation/pages/dashboard_screen.dart` |
| **Tests** | `test/features/inventory_conversion/` |
