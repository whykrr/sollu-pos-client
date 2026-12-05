# 04. UI Standards

## Typography
- Gunakan `GoogleFonts.plusJakartaSansTextTheme()`. Pastikan ukuran font diskalakan berdasarkan ukuran layar jika perlu (hindari hardcode ukuran yang terlalu kecil di layar besar atau terlalu besar di layar kecil).

## Colors (High Contrast & Elegant)
Patuhi `SolluColors` yang telah disesuaikan untuk kontras tinggi dan aman untuk berbagai *color gamut* monitor:
- **Primary (Navy Blue):** `#1E3A8A` (Lebih gelap dari sebelumnya untuk kontras teks putih yang lebih tajam).
- **Primary Tint & Border (Active Filter/KPI):** `SolluColors.primaryTint` (`#EFF6FF`) & `SolluColors.primaryBorder` (`#93C5FD`).
- **Secondary (Teal/Turquoise):** `#0F766E` (Mengurangi saturasi berlebih agar tidak ambigu pada monitor lama).
- **Background:** `#F1F5F9` (Slate 100, memberikan batas yang jelas dengan komponen *Surface* `#FFFFFF`).
- **Surface Muted & Slate Borders:** `SolluColors.surfaceMuted` (`#F8FAFC`), `SolluColors.border` (`#E2E8F0`), `SolluColors.borderHover` (`#CBD5E1`).
- **Text:** `#0F172A` (Sangat gelap mendekati hitam untuk memastikan keterbacaan optimal).
- *Catatan:* Hindari penggunaan warna abu-abu muda (`#94A3B8`) pada teks di atas latar belakang putih/terang jika tidak memenuhi standar aksesibilitas WCAG AA (minimal rasio 4.5:1). Gunakan `#475569` untuk teks sekunder.

## Styling & Bentuk
- Border radius: **8px** untuk kontrol filter/toolbar (`SolluActionBar`, `SolluFilterDropdown`, `SolluFilterSegmented`, `SolluFilterSearch`), **12px** untuk kontainer kartu/tabel utama & input form, **16px–20px** untuk dialog/modal.
- Shadow:
  - **Zero Shadow Invariant (Layar Data Table / Manajemen):** Kontainer utama, KPI strip, filter bar, dan tabel di halaman penuh **DILARANG** memakai `BoxShadow` berat; gunakan `border: Border.all(color: SolluColors.border)` di atas background `#F1F5F9` agar selaras dengan `sollu-app`.
  - Shadow hanya digunakan secara tipis untuk overlay melayang (popup dropdown, modal, toast).

## Responsiveness & Adaptive UI
Sesuaikan desain secara responsif untuk layar sentuh (tablet/mobile Android) serta layar desktop (macOS & Windows):
- **Responsive Breakpoints:** 
  - Mobile/Kecil: `< 600px`
  - Tablet/Menengah: `600px - 1024px`
  - Desktop/Besar: `> 1024px`
- Gunakan `LayoutBuilder` atau `MediaQuery` untuk merender layout yang berbeda (misal: *Grid* 2 kolom di tablet, 4 kolom di desktop).
- Jangan gunakan *fixed width/height* secara absolut (`width: 300`) jika bisa menggunakan fleksibilitas layar (`Expanded`, `Flexible`, atau persentase lebar layar).
- Pastikan interaksi layar sentuh (tablet) memiliki ruang bernapas (*padding*) antar elemen untuk mencegah salah sentuh (*fat finger*), pertahankan *tap target* minimal `48x48 dp`.

## Dual-Mode POS & Fast Retail Keyboard Operation
- **Auto-Detection Default:**
  - Desktop (macOS, Windows, Linux) $\rightarrow$ Default ke **Fast Retail Mode** (fokus tabel keranjang ringkas, barcode autofocus terus-menerus, navigasi keyboard penuh).
  - Tablet / Mobile $\rightarrow$ Default ke **Visual Touch Mode** (katalog grid gambar, tap target besar 48x48 dp).
  - Kasir dapat mengubah preferensi secara manual melalui Pengaturan Kasir (*manual override*).
- **Persistent Barcode Autofocus:**
  - Pada mode Fast Retail, field input barcode/pencarian wajib mempertahankan autofocus terus-menerus (`autofocus: true`, `FocusNode(canRequestFocus: true)`).
  - Autofocus tidak boleh merebut fokus saat dialog aktif (modal pembayaran, varian, diskon) terbuka.
- **Standar PPN Inklusif 11% Non-Aditif:**
  - Pada sistem retail Indonesia dengan harga termasuk pajak (PPN Inklusif), pajak diekstraksi dari total kotor:
    $$\text{Pajak} = \text{Subtotal} - \left(\frac{\text{Subtotal}}{1 + \frac{\text{TaxRate}}{100}}\right)$$
  - Pajak **DILARANG** ditambahkan kembali ke grand total. Grand total tetap bernilai subtotal dikurangi diskon.
- **Pembulatan Uang Tunai (Cash Rounding):**
  - Pembulatan ke kelipatan Rp 100 terdekat hanya berlaku untuk metode pembayaran Tunai (`Cash`). Pembayaran non-tunai (QRIS, Kartu, Transfer) tetap menggunakan nominal eksak.

### Fast Retail 100% Keyboard Operation & Focus Integrity
- **Eliminasi Numpad di Checkout Kasir Cepat:**
  - Form checkout kasir cepat tidak menyertakan on-screen numpad touch. Navigasi dan penginputan nominal memanfaatkan 100% physical keyboard.
- **Isolasi Fokus & Anti-Focus Stealing pada Quick Cash Chips:**
  - Komponen chip template nominal (misal Rp 50.000, Rp 100.000) DILARANG menggunakan widget focusable yang merebut fokus saat diklik (seperti `ActionChip` standar).
  - Wajib dibungkus dengan `Focus(canRequestFocus: false, skipTraversal: true, descendantsAreFocusable: false)` dan segera memanggil `_cashReceivedFocusNode.requestFocus()` agar kursor tetap aktif di field nominal dan penekanan `Enter` berikutnya langsung menyelesaikan transaksi (*tender*).
- **Standar Input Uang Diterima & Shortcut Nominal:**
  - Default input uang diterima wajib kosong (bukan otomatis terisi uang pas).
  - Tombol `Space` memicu nilai "Uang Pas".
  - Shortcut `Ctrl+1..4` atau `F1..F4` memilih template nominal kelipatan secara langsung. Tombol `ArrowDown` dan `ArrowUp` pada field nominal dapat digunakan untuk berpindah (*cycle*) antar opsi pecahan tanpa menghilangkan fokus input.
- **Hardware Barcode Scanner Suffix Suppression:**
  - Scanner fisik (wedge USB/Bluetooth) sering mengirimkan akhiran `\r\n` atau duplicate Enter setelah pembacaan barcode.
  - Untuk mencegah dialog checkout terbuka otomatis saat input omni-bar dikosongkan:
    - Pasang cooldown window minimal 300ms pada `HardwareScannerListener` untuk menelan whitespace/Enter pasca-scan.
    - Pasang debounce cooldown minimal 600ms pada handler Enter omni-bar kosong sebelum memicu dialog checkout.
- **Enforce Variant/SKU First (Abaikan Mode Tampilan Produk):**
  - Mode Fast Retail wajib mengabaikan preferensi tampilan produk (`posDisplayModeProvider`) dan selalu beroperasi pada level Variant / ProductItem / SKU diskrit.
  - Dialog pemilihan varian (`VariantDialog`) ditiadakan pada kasir cepat: setiap scan barcode atau pencarian dropdown langsung memasukkan item varian ke keranjang.
  - Kolom varian pada tabel keranjang ditiadakan (nama varian ditampilkan inline menyatu dengan nama produk).
  - Tipe pesanan otomatis terkunci ke `walk-in`.
- **Cetak Ulang Struk & Dialog Batal:**
  - Karena struk tercetak otomatis sesuai pengaturan merchant, ganti tombol cetak menjadi "Cetak Ulang Struk" (`Ctrl+P` / `F12`).
  - Dialog batal keranjang (*void*) wajib mendukung penuh keyboard operation: default fokus tombol wajib berada pada **`[ Ya, Batalkan (Enter) ]`** (`_focusedButtonIndex = 1`) sehingga kasir dapat membatalkan transaksi cukup dengan menekan tombol `Enter`, dan menekan `Esc` jika ingin kembali ke transaksi.

### Focus Scope Stack (`PosKeyboardManager`)
- Navigasi keyboard kasir cepat dikendalikan oleh state stack hierarkis terpusat:
  $$\text{omniSearch (L0)} \longrightarrow \text{cartTable (L1)} \longrightarrow \text{modalDialog (L2)}$$
- Seluruh event shortcut keyboard terisolasi berdasarkan layer aktif:
  - Layer modal dialog (`PosFocusScope.modalDialog`) memblokir shortcut level keranjang dan omni-search agar tidak tumpang tindih.
  - Setiap modal/dialog wajib mendaftarkan diri via `PosKeyboardManager.instance.pushScope(PosFocusScope.modalDialog)` saat `initState()` dan memanggil `popScope()` saat `dispose()`.
  - Perpindahan fokus antar kontrol (seperti `Tab` / `Shift+Tab` atau `ArrowLeft` / `ArrowRight`) dikelola lokal per dialog tanpa merusak stack global.

## Standar Layout Screen Data Table (`sollu-app` MainPage Parity)

Setiap layar di `sollu-pos-client` yang menampilkan **Data Table / Katalog / Daftar Manajemen** (seperti `ProductsScreen`, `HistoryScreen`, atau screen daftar master/laporan baru) **WAJIB** mengikuti arsitektur 5-slot `MainPage` dan komponen reusable di `lib/core/widgets/filter/`:

1. **Slot 1 — Header (`AppBar`):**
   - `backgroundColor: SolluColors.surface`, `surfaceTintColor: Colors.transparent`, `elevation: 0`, dengan `bottom` `Divider(height: 1, color: SolluColors.border)`.
   - Berisi judul utama (`17px` bold) + subjudul deskripsi singkat (`11.5px` `SolluColors.textMuted`), indikator status/sync di kanan, dan tombol aksi utama.
2. **Slot 2 — KPI Summary Strip (Opsional/Direkomendasikan):**
   - Menampilkan hingga 4 kartu metrik ringkas yang interaktif (*click-to-filter*) dengan border `SolluColors.border` (`primaryTint` + `primaryBorder` saat aktif).
   - Desktop (`>= 860px`): 1 baris 4 kolom (`Row` + `Expanded`); Tablet/Mobile (`< 860px`): grid `2x2` (`Column` + `Row`).
3. **Slot 3 — Toolbar Filter (`SolluActionBar` & Core Filter Widgets):**
   - **WAJIB** menggunakan widget standar di `lib/core/widgets/filter/`:
     - `SolluActionBar`: Desktop (`>= 768px`) 1 baris (`filters` scrollable horizontal di kiri dengan fade mask; `search`, `tools`, `primaryAction` di kanan); Mobile (`< 768px`) 2 baris (`search` + `primaryAction` di atas; `[...filters, ...tools]` scrollable di bawah).
     - `SolluFilterDropdown<T>`: Tinggi seragam `34px`, highlight `"Label: Value"` saat aktif, otomatis *searchable* bila opsi > 6, mendukung opsi reset `"Semua"` dan badge jumlah.
     - `SolluFilterSegmented<T>`: Tinggi `34px`, track `SolluColors.background`, tab aktif putih, mendukung count badge atau icon-only tooltip (mis. toggle `Tabel` vs `Grid`).
     - `SolluFilterSearch`: Tinggi `34px`, prefix ikon cari, tombol clear `×`, mendukung `FocusNode` (`Ctrl+F`).
   - Tombol `Reset` ditempatkan di area `tools` (bukan di ujung kanan track filter yang bisa terpotong saat scroll) dan hanya tampil saat ada filter aktif.
4. **Slot 4 — Kontainer Data Table / Grid (`Expanded`):**
   - Dibungkus kontainer putih (`SolluColors.surface`), `BorderRadius.circular(12)`, `Border.all(color: SolluColors.border)`, tanpa `BoxShadow`.
   - **Mode Tabel (`>= 768px`):** Header sticky berlatar `SolluColors.background` (`height: 40px`, border bawah `SolluColors.border`), judul kolom *sortable* dengan ikon arah sort, dibungkus `Scrollbar` + `SingleChildScrollView(scrollDirection: Axis.horizontal)` dengan `minTableWidth` memadai (`>= 920px`), baris tervirtualisasi `Expanded(child: ListView.separated(...))`, hover state `SolluColors.surfaceMuted`, dan *row-click* membuka dialog detail read-only.
   - **Mode Mobile (`< 768px`):** Otomatis beradaptasi menjadi daftar kartu ringkas ramah sentuhan (*tap target* `>= 48dp`), memakai `Wrap` untuk pasangan harga + badge stok agar bebas overflow.
   - **Mode Grid (jika didukung):** Gunakan `SliverGridDelegateWithMaxCrossAxisExtent` dengan `mainAxisExtent` eksplisit agar kartu tidak pernah *overflow* pada berbagai lebar jendela desktop.
5. **Slot 5 — Footer Ringkasan:**
   - `Row` dengan teks kiri terbungkus `Expanded` (`Menampilkan X dari Y item`) dan teks kanan `Flexible` (`maxLines: 1, overflow: TextOverflow.ellipsis`).

### Guardrail Teknis Layar Data Table & Multi-Platform
- **Larangan `Spacer` / `Expanded` di dalam `Wrap`:** DILARANG keras menaruh `Spacer()` atau `Expanded()` sebagai child langsung dari `Wrap` (memicu error `ParentDataWidget` dan menyebabkan layar blank pada Windows/Desktop).
- **Ukuran `Switch.adaptive` di Kolom Tabel:** Jangan hanya mengandalkan `Transform.scale` karena lebar layout `Switch` tetap ~59px. Bungkus dengan `SizedBox(width: 44, height: 26, child: FittedBox(fit: BoxFit.contain, child: Switch.adaptive(...)))` dan beri lebar kolom cukup (`>= 156px` jika bersama badge status).
- **Pemisahan Stream Manajemen vs Kasir:** Layar daftar data produk/master dilarang memakai stream kasir yang memfilter `is_active = 1` saja (`posItemsProvider`); gunakan stream manajemen terpisah (`productsManagementItemsProvider`) agar item nonaktif tetap terlihat dan dapat diaktifkan kembali.
- **Validasi Nilai Dropdown Pasca-Sync:** Selalu validasi ID filter terpilih terhadap daftar opsi terbaru sebelum merender dropdown agar tidak memicu assertion jika master data berubah saat sinkronisasi.
