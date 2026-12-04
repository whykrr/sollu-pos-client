# 08. Offline-First Mandate

- **Wajib Offline-First:** Seluruh fitur transaksi dan inventori HARUS didesain agar dapat bekerja sepenuhnya tanpa koneksi internet.
- **Data Flow:** Aplikasi membaca dan menulis HANYA ke database SQLite lokal (`Drift`).
- **Pengecualian:** Pengecualian offline-first HANYA berlaku untuk proses autentikasi pertama, konfigurasi/pairing device, atau pengambilan data master awal.
- **Isolasi Device Auth & Error Handling Invariants:**
  - Token sesi perangkat dan basis data Drift lokal **DILARANG KERAS DIHAPUS / DI-UNPAIR** ketika menerima respon HTTP `403` (`OUTLET_INACTIVE`) atau HTTP `402` (`SUBSCRIPTION_EXPIRED`).
  - **HANYA** respon HTTP `401` dengan `error_code: DEVICE_UNPAIRED` yang diizinkan untuk membersihkan kredensial lokal.
  - Untuk status outlet dinonaktifkan (`OUTLET_INACTIVE`), kunci tampilan kasir secara elegan menggunakan modal non-dismissible `OutletInactiveDialog` yang dilengkapi panduan operasional kasir serta tombol interaktif periksa status (`GET /v1/pos/device/status`).
- **Invarian Sync Engine V2 (Anti-Drift & Terpusat):**
  - **DILARANG** memutasi `inventories.stock` secara langsung saat transaksi/void lokal; catat mutasi stok pending di `local_stock_reservations` bersama `sync_outbox` dan baca stok kasir melalui rumus *Effective Local Stock*.
  - **DILARANG** mem-bypass `syncEngineProvider` atau menulis `DateTime.now()` lokal sebagai sync cursor (`sync_states.server_cursor` hanya boleh diisi dari respon server).
  - **DILARANG** membuat tombol/overlay sync manual baru di halaman UI; gunakan widget terpusat `SyncStatusButton` dan `SyncCenterDialog`.
  - Lihat skill `domain-offline-sync` untuk peta file lengkap (*zero-scan*) sebelum memodifikasi alur sinkronisasi.
