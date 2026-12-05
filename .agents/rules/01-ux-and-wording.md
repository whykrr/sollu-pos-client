# 01. UX & Wording untuk POS Client

- **Tap Targets:** Minimal 48x48 dp untuk semua tombol interaktif, karena digunakan di lingkungan kasir yang butuh kecepatan.
- **Offline States:** Berikan indikator visual yang jelas saat perangkat kehilangan koneksi (misal, badge merah di header).
- **Kecepatan Transaksi:** Hindari loading screen panjang. Gunakan optimistik UI untuk *add to cart* atau proses bayar.
- **Wording Standar SaaS/ERP:** Singkat, jelas, natural, dan profesional dalam Bahasa Indonesia yang dipahami kasir maupun pemilik usaha. Dilarang keras menampilkan jargon developer, protokol, atau istilah teknis mentah di UI maupun label enum (contoh: hindari `PHP Native`, `GS v 0`, `ESC *`, `Chars`, `Default OS`, `Error 500`, `Endpoint`, `SQLite`).

## Standar UI Layar Pengaturan (Settings Screen)
Gunakan pola implementasi `lib/features/settings/presentation/pages/printer_settings_screen.dart` sebagai acuan untuk seluruh layar pengaturan dan sub-halaman/dialog turunannya:
- **Progressive Disclosure (UX Minimalis):** Tampilkan langsung hanya status utama, pengaturan inti, dan sakelar yang paling sering dipakai. Opsi teknis atau jarang diubah wajib dilipat ke dalam bagian **Pengaturan Lanjutan** (*collapsible*), tertutup secara *default*.
- **Single-Control Principle:** Jangan menduplikasi kontrol untuk satu nilai yang sama (misalnya, gunakan stepper `+/-` saja tanpa `Slider` tambahan).
- **Layout Responsif & Anti Nested-Scroll:** Pada layar lebar (desktop/tablet), bungkus konten utama dengan `Center` + `ConstrainedBox(maxWidth: 720)`. Hindari `TabBarView` dengan tinggi tetap (`SizedBox(height: ...)`) di dalam halaman scroll; gunakan *segmented tab switcher* yang merender konten langsung di dalam scroll utama.
- **Konsistensi Visual:** Gunakan kartu putih (`SolluColors.surface`, `borderRadius: 20`), kontrol/input `borderRadius: 12`, dan bayangan ambient tipis (`blurRadius: 15`, `alpha: 0.04`).
- **Mode Developer (Hidden Diagnostic Gate):** Info teknis mentah & path penyimpanan lokal (`StoragePathsService`) dilarang tampil secara default. Hanya boleh diakses melalui **7x ketuk pada tile Versi Aplikasi** (`developerModeProvider` persisten di `SharedPreferences`), wajib menyediakan *switch* nonaktif, dan tetap memakai label aman (mis. `Alamat Server`, hindari `API`) agar lolos guard tes UI.
