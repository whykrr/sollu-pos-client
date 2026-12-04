---
name: sollu-client
description: Panduan arsitektur komprehensif untuk client app Sollu POS.
---
# Sollu Client Guidelines
Gunakan skill ini saat mengerjakan fitur inti pada aplikasi POS, merapikan struktur direktori Clean Architecture, atau memastikan konsistensi UI/UX secara keseluruhan.

---

## 1. Clean Architecture & Feature-First Directory
- Seluruh kode fitur berada di bawah `lib/features/<feature>/`:
  - `presentation/`: Views, widgets, controllers/notifiers (Riverpod).
  - `domain/`: Entities, value objects, domain interfaces.
  - `data/`: Repositories, models/DTOs, remote data sources (Dio), local DAOs (Drift).
- Core & Shared logic berada di bawah `lib/core/` (services, database, router, utils, constants).

---

## 2. Arsitektur Dual-Mode Kasir (Visual Touch vs Fast Retail)
Aplikasi kasir Sollu POS mendukung dua mode antarmuka terpisah dengan karakteristik arsitektural yang berbeda:

1. **Visual Touch Mode (Resto / Kafe / Butik):**
   - Berorientasi pada layar sentuh (tablet/handheld).
   - Katalog berbasis grid gambar dengan tap target minimal 48x48 dp.
   - Dialog pemilihan varian interaktif (`VariantDialog`).
   - Checkout menggunakan drawer fullscreen yang ramah sentuhan.

2. **Fast Retail Mode (Minimarket / Toko Kelontong / Apotek):**
   - Berorientasi 100% pada keyboard dan barcode scanner fisik.
   - Form pencarian omni-bar dengan auto-focus persisten.
   - **Enforce Variant/SKU First:** Mengabaikan `posDisplayModeProvider`, langsung menambahkan varian diskrit ke keranjang tanpa dialog varian.
   - Keranjang berbentuk tabel data ringkas tanpa kolom varian berlebih.
   - Checkout berbentuk modal dialog ringkas dengan shortcut keyboard penuh dan perlindungan terhadap suffix Enter scanner.

---

## 3. Toolset & Cakupan MCP (Backend vs Client)
- **POS Client (Flutter):**
  - Mengandalkan `flutter analyze` (`flutter_lints`), mocktail, dan Drift in-memory untuk automated testing.
  - Integritas aturan lokal dikawal oleh `.agents/rules/` (01 s.d. 10).
- **Backend MCP Server (`sollu-project`):**
  - Beroperasi pada repository Laravel `sollu-app` untuk verifikasi PHP enum integrity, tenant isolation, feature gating stack, dan inventory movement ledgers.
  - Tidak digunakan secara langsung untuk memanipulasi kode Flutter, tetapi menjadi referensi kontrak data dan skema bisnis bersama.
