# Sollu POS Client - AI Agent Guidelines

## 1. Project Context & Stack
- **Framework:** Flutter (Dart 3)
- **Architecture:** Clean Architecture (Feature-first: lib/features/)
- **State Management:** Riverpod (`flutter_riverpod`)
- **Local Database:** Drift (SQLite)
- **Networking:** Dio
- **Routing:** GoRouter

## 2. Core Rules Hierarchy (`.agents/rules/`)
Before designing or modifying code, ensure compliance with the standing rules:
- `01-ux-and-wording.md`: Mobile UX, tap targets, offline states, tone of voice.
- `02-clean-architecture.md`: Presentation, Domain, Data layers, Riverpod DI.
- `03-auth-and-enums.md`: Dart Enums SSOT, secure storage, local PIN auth, synced tiered permissions.
- `04-ui-standards.md`: SolluColors, Plus Jakarta Sans, widget styling.
- `05-data-standards.md`: Dio repositories, Drift local database, schemaVersion increment & onUpgrade immutability.
- `06-tooling-and-testing.md`: `flutter_lints`, Mocktail, widget tests.
- `07-git-and-changelog.md`: SemVer, Conventional Commits, Git Tag SSOT client release parameter.
- `08-offline-first.md`: Mandatory offline-first design using local DB.
- `09-api-contract-standards.md`: Syncing models with Laravel backend endpoints, model resilience & backward compatibility.
- `10-multi-platform-support.md`: Code compatibility across Android, macOS, and Windows.

## 3. On-Demand Domain Skills (`.agents/skills/`)
- `sollu-client`: Main reference for the POS client architecture.
- `domain-product`: Drift SQLite schema v12, deterministic payment priority, multi-key omni-search, Fast Retail keyboard-first operations, scanner suffix suppression, focus isolation, decoupled stock (∞), and supervisor void.
- `riverpod-development`: State management, caching, Riverpod best practices.
- `drift-database`: SQLite, DAO, and schema migrations.
- `domain-offline-sync`: Queueing, retry mechanisms, resolving conflicts.
- `domain-stock-conversion`: 1:1 Stock Conversion (Drift v19, offline intra-outlet outbox vs online cross-outlet, Effective Local Stock, Dual-Gate HPP, file map).
- `domain-pos-printing`: Thermal printing over Bluetooth/USB.
- `api-contract-standards`: Shared guide for syncing backend and frontend data.
- `domain-windows-release`: Windows ZIP self-update, failed update Discord error reporting, `APP_PUBLISHER` `.env` & `AppData` migration, and Developer Mode storage paths.

## 4. Essential Commands & Verification
- **Code Generation:** `flutter pub run build_runner build --delete-conflicting-outputs`
- **Linter:** `flutter analyze`
- **Testing:** `flutter test`

## 5. Scratchpad / Planning / Context & Active Clarification

- **Protokol Turn Pertama & /goal (READ-ONLY):** Turn pertama atau setiap pemanggilan perintah `/goal` SELALU berstatus **READ-ONLY**. Dilarang keras memodifikasi, membuat, atau menghapus file apa pun sebelum artefak rencana (`/plan`) disetujui.
- **Eksplorasi & Perencanaan Wajib:** Setiap tugas baru WAJIB diawali dengan eksplorasi kode menyeluruh dan pembuatan `/plan` terstruktur (asumsi, dependensi terdampak, dan batasan arsitektur).
- **Persetujuan Eksplisit Sebelum Mutasi:** Tunggu persetujuan eksplisit (seperti *"Lanjutkan"* atau *"Eksekusi"*) dari pengguna sebelum memanggil tool penulisan/modifikasi file atau eksekusi perintah terminal yang merusak/mengubah state.
- **Klarifikasi Aktif:** Jika ada informasi kritis, API contract, atau edge case yang ambigu, jangan menebak atau mengasumsikan implementasi. Kumpulkan pertanyaan tersebut dalam daftar poin terstruktur dan berikan rekomendasi opsi terbaik untuk dikonfirmasi sebelum melanjutkan. 
