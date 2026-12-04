---
name: domain-product
description: >-
    Knowledge and standards for Product, POS Catalog & Payment Domain in Sollu POS Client. Covers Drift SQLite
    schema v12 (ProductItems, PaymentMethods, @TableIndex), PosRepository omni-search,
    deterministic industry-standard payment priority, aggregative parent-child category filter,
    VariantDialogNotifier SQLite pivot resolution, CartItem & CartProvider modifier deduplication,
    decoupled infinite stock (Stok: ∞), Fast Retail keyboard shortcuts, and supervisor void.
    Activate whenever working on POS catalog, product search, variant dialog, cart, payment methods, or sync absorption.
---

# Domain Skill: Modul Produk, Katalog POS & Metode Pembayaran

Panduan arsitektur dan aturan baku untuk **Modul Produk, Katalog Kasir, dan Metode Pembayaran** pada **Sollu POS Client** (Flutter, Drift SQLite, Riverpod).

---

## 1. Skema Database Lokal Drift (v12)

Tabel master data didefinisikan di `lib/core/database/tables/master_data_tables.dart`:

```
┌────────────────────────────────────────────────────────────────────────┐
│                         Drift SQLite Schema                            │
├──────────────────────────────┼─────────────────────────────────────────┤
│ Products                     │ Data produk induk (name, category_id)   │
│ ProductItems                 │ Unit item: barcode, sku, price, combi   │
│ ProductItemVariantGroup...   │ Pivot item_id <-> variant_group_opt_id  │
│ VariantGroups                │ Kelompok varian (Ukuran, Level)         │
│ VariantGroupOptions          │ Nilai opsi (S, M, Pedas, Manis)         │
│ ModifierGroups (+Options)    │ Add-ons & opsi tambahan                 │
│ Categories                   │ Kategori induk & anak                   │
│ Inventories                  │ Saldo stok lokal (left joined)          │
│ PaymentMethods (v12)         │ Metode pembayaran kasir (aturan industri)│
└──────────────────────────────┴─────────────────────────────────────────┘
```

### Karakteristik Kunci
- `ProductItems.variantCombination`: Berisi string kombinasi (e.g. `"Merah, XL"`) untuk produk varian, atau `null` untuk produk single.
- Skema v10 menambahkan tabel `ProductItems` dan `ProductItemVariantGroupOptions` dengan foreign key non-destructive migration di `app_database.dart`.
- Skema v11 menambahkan indeks `@TableIndex` pada foreign keys utama (`product_id`, `sku`, `barcode`).
- **Skema v12 (Payment Methods Standar Industri):**
  - Kolom legacy `sort_order` dan `local_sort_order` dihapus total dari tabel `PaymentMethods`.
  - Penambahan kolom operasional: `provider`, `account_number`, `account_name`, `reference_policy` ('optional' | 'mandatory' | 'hidden'), `open_cash_drawer`, `instructions`, `qr_image_url`, dan `is_system`.
  - **Urutan Deterministik Standar Industri:** Seluruh tombol pembayaran kasir diurutkan secara otomatis melalui `activePaymentMethodsProvider`:
    $$\text{CASH (1)} \rightarrow \text{QRIS (2)} \rightarrow \text{EDC (3)} \rightarrow \text{EWALLET (4)} \rightarrow \text{BANK\_TRANSFER (5)} \rightarrow \text{CUSTOM (6)}$$
    Di dalam kelompok yang sama, diurutkan berdasarkan $\text{isSystem DESC} \rightarrow \text{name ASC}$.
  - Kasir UX:
    - `CASH`: Kembalian cepat, pembukaan laci kasir mengikuti konfigurasi `openCashDrawer`.
    - `QRIS`: Tampilan QR Statis visual dengan tap-to-zoom modal.
    - `BANK_TRANSFER`: Kartu informasi rekening lengkap dengan tombol 1-tap "Salin Rekening".
    - `EDC / EWALLET`: Tampilan provider dan validasi wajib nomor referensi jika `referencePolicy == 'mandatory'`.

---

## 2. Kueri Katalog `PosRepository` & Omni-Search

Pencarian produk kasir di `lib/features/pos/data/pos_repository.dart` berpusat pada `ProductItems` yang di-inner join ke `Products` dan left join ke `Inventories`.

### Hirarki Prioritas Omni-Search
Pencocokan multi-kunci instan mengevaluasi prioritas:
$$\text{Barcode Item} \rightarrow \text{SKU Item} \rightarrow \text{Barcode Induk} \rightarrow \text{SKU Induk} \rightarrow \text{Nama Produk} \rightarrow \text{Kombinasi Varian}$$

Backend menjamin secara mutlak integritas unik silang (*cross-field collision prevention*): nilai Barcode tidak akan pernah sama dengan SKU mana pun di merchant yang sama (dan sebaliknya). Hal ini menghilangkan ambiguitas atau *false match* pada scanner fisik kasir maupun kueri multi-kunci POS lokal.

### Filter Kategori Agregatif
Pemilihan kategori induk (`parent_id = null`) secara otomatis mengikutsertakan seluruh sub-kategori di bawahnya melalui ekspresi rekursif Drift SQLite:
```dart
category_id IN (parent_id, child_id_1, child_id_2...)
```

### Resolusi Varian Kardinalitas Tepat (`findProductItemIdForVariants` & Exact Relational Division)
Untuk mencegah *false-positive* saat kombinasi varian baru dipilih atau dicocokkan, kueri SQLite dan TransactionRepository mewajibkan pembagian relasional eksak (*Exact Relational Division*):
$$\text{COUNT}(variant\_group\_option\_id) = N \quad \text{DAN} \quad (SELECT\ COUNT(*)\ FROM\ pivot\ WHERE\ item = current) = N$$

```sql
SELECT product_item_id FROM product_item_variant_group_options piv
WHERE variant_group_option_id IN (:selectedOptionIds)
GROUP BY product_item_id
HAVING COUNT(DISTINCT variant_group_option_id) = :selectedCount
AND (SELECT COUNT(*) FROM product_item_variant_group_options WHERE product_item_id = piv.product_item_id) = :selectedCount
```
Subquery ini menjamin bahwa varian yang memiliki kelompok varian tambahan (*superset*) tidak akan terpilih secara salah saat pengguna hanya memilih sebagian opsi.

### Kueri Defensif Single-Row Drift SQLite
Method `SelectStatement.getSingleOrNull()` melempar fatal exception `StateError: Bad state: Too many elements` jika kueri mengembalikan lebih dari 1 baris. Seluruh kueri single-row pada tabel/relasi 1-to-many (`inventories`, `inventory_item_variant_group_options`, `transaction_promos`) **WAJIB menambahkan `..limit(1)`**.

### Dukungan Produk Layanan (Non-Stok & Non-Varian)
- Produk bertipe `service` ditampilkan di katalog POS dengan badge non-inventori (`Stok: ∞`).
- Pada omni-search, scanner kasir mencocokkan `barcode` atau `sku` layanan dengan prioritas yang setara dengan produk tunggal (single product).

---

## 3. Alur Dialog Varian & Keranjang Kasir

### Dynamic Variant Resolution (`VariantDialogNotifier`)
- Mengambil opsi terpilih dan memanggil `posRepo.findProductItemIdForVariants(productId, selectedOptionIds)`.
- Jika valid $\rightarrow$ memperbarui harga, SKU, dan ketersediaan stok, serta menyetel `clearErrorMessage: true`.
- Jika kombinasi tidak valid $\rightarrow$ menampilkan banner pesan error `"Kombinasi varian ini tidak tersedia"`.

### Normalisasi Modifier & Deduplikasi Keranjang (`CartProvider`)
- Penambahan item ke keranjang belanja menggabungkan item jika `productItemId` identik dan komposisi modifier sama.
- Fungsi `_modifiersEqual` menggunakan `DeepCollectionEquality.unordered()` dengan menyingkirkan kelompok list kosong (`e.value.isNotEmpty`), sehingga `{}` dan `{'Topping': []}` dianggap identik.

### Invarian Pemetaan `inventoryItemId` pada Keranjang
- Pada mode produk (`isProductMode = true`), `inventoryItemId` wajib diambil dari `item.inventory?.id` atau lookup inventori yang sah.
- DILARANG KERAS me-fallback `inventoryItemId` ke `matchedItem.id` (`product_item_id`). `product_item_id` bukan entitas inventori; menggunakannya menyebabkan kueri saldo lokal SQLite gagal dan mengirimkan ID invalid ke API transaksi backend.

### Penanganan Stok Decoupled (`track_inventory = false`)
- Produk tanpa pelacakan stok menampilkan badge visual **`Stok: ∞`** (`Icons.all_inclusive_rounded`).
- Validasi stok kasir dan `TransactionRepository` tidak pernah memblokir checkout untuk item non-inventori.

---

## 4. Matriks Shortcut & Standar Operasional Keyboard Kasir Fast Retail

### Focus Scope Stack (`PosKeyboardManager`)
- Manajemen fokus dan keyboard shortcut kasir cepat dikendalikan oleh state stack hierarkis terpusat:
  $$\text{omniSearch (L0)} \longrightarrow \text{cartTable (L1)} \longrightarrow \text{modalDialog (L2)}$$
- Layer aktif (`modalDialog`) mengisolasi input keyboard agar shortcut di layer bawah (seperti `F1`, `F12`, atau `Delete`) tidak tumpang tindih.
- Dialog mendaftarkan diri via `PosKeyboardManager.instance.pushScope(PosFocusScope.modalDialog)` saat `initState()` dan memanggil `popScope()` saat `dispose()`.
- **Default Focus Dialog Batal Transaksi:**
  - `FastRetailCancelCartDialog` wajib mengarahkan fokus awal ke tombol `[ Ya, Batalkan (Enter) ]` (`_focusedButtonIndex = 1`).
  - Kasir cukup menekan `Enter` untuk mengeksekusi pembatalan transaksi, atau `Esc` untuk menutup dialog.

### Matriks Tombol Cepat (Fast Retail Keymap)
| Shortcut | Konteks | Fungsi Operasional Kasir |
| :--- | :--- | :--- |
| `F1` | Katalog / Global | Fokus Omni-bar / Buka Dropdown Pencarian |
| `F2` | Keranjang | Edit Qty Item Baris Aktif |
| `F3` | Header | Pilih / Input Data Pelanggan |
| `F4` | Header | Terapkan Diskon / Voucher Nota |
| `F8` | Transaksi | Quick Pay Tunai Pas & Cetak Struk Instan |
| `F9` | Transaksi | Parkir / Tahan Keranjang (Hold Bill) |
| `F10` | Transaksi | Panggil Keranjang Tertahan (Recall Bill) |
| `F12` / `Enter` (Kosong) | Global | Buka Dialog Checkout Pembayaran |
| `Esc` | Keranjang | Buka Dialog Batal Transaksi (Void Keranjang) |
| `+` / `-` | Keranjang | Tambah / Kurangi Qty Item Terpilih |
| `Delete` / `Backspace` | Keranjang | Hapus Item Baris Terpilih |
| `Ctrl+Enter` / `Enter` | Dialog Checkout | Konfirmasi & Selesaikan Transaksi (*Tender*) |
| `Space` | Dialog Checkout | Masukkan Nominal Tunai Pas (Exact Cash) |
| `Ctrl+1` – `Ctrl+4` | Dialog Checkout | Pilih Template Nominal Cepat (Rp 50k, 100k, 200k, dll) |
| `ArrowUp` / `ArrowDown`| Dialog Checkout | Navigasi Siklus Pecahan Nominal Tunai |
| `Ctrl+P` | Selesai Bayar | Cetak Ulang Struk (*Reprint Receipt*) |

### Penanganan Barcode Scanner Hardware Wedge
- Scanner fisik membaca barcode sebagai pengetikan keyboard cepat dan diakhiri dengan carriage return / line feed (`\r\n`).
- `HardwareScannerListener` menangkap urutan karakter ini dan memberlakukan `_lastScanCompletedAt` cooldown sebesar 300ms untuk menelan `\n` dan Enter residu.
- `FastRetailHeader` memeriksa cooldown 600ms dari submit terakhir; jika omni-bar kosong ditekan Enter dalam rentang cooldown, event diabaikan agar tidak salah membuka dialog checkout.

### Standar Dialog Checkout Kasir Cepat
1. **Pilihan Metode Pembayaran Dinamis:**
   - Hanya metode pembayaran aktif yang dimuat dari `activePaymentMethodsProvider`.
   - Mengikuti urutan industri baku: Tunai $\rightarrow$ QRIS $\rightarrow$ EDC $\rightarrow$ E-Wallet $\rightarrow$ Bank Transfer.
   - Pilihan QRIS menampilkan sub-kategori tipe QRIS (misal Statis vs Dinamis) yang dapat dipilih melalui keyboard tanpa mouse.
2. **Anti-Focus Stealing pada Quick Cash Chips:**
   - Chip nominal tidak boleh mengambil fokus input (`canRequestFocus: false`, `descendantsAreFocusable: false`).
   - Kursor teks wajib dipertahankan pada input nominal tunai agar `Enter` selalu mengeksekusi pembayaran secara instan.
3. **Pemberlakuan Variant/SKU First:**
   - Kasir cepat mengabaikan pengaturan `posDisplayMode` dan selalu beroperasi langsung pada item varian/SKU diskrit tanpa modal pemilihan varian.

---

## 5. Void Transaksi & Sinkronisasi Multi-Tender & Modifiers JSON
- Transaksi kasir menyertakan seluruh detail array `payments` (multi-tender) dan `modifiers` JSON per item.
- Modul Void Transaksi: Memerlukan otorisasi PIN supervisor, membatalkan transaksi hari berjalan pada shift kasir aktif, serta memulihkan saldo inventori dan layer FIFO di cloud.
