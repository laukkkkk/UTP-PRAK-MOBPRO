# Ingatin

Aplikasi mobile **Ingatin** berbasis Flutter untuk mencatat dan memantau tugas kuliah, pekerjaan freelance, catatan, dan to-do dalam satu tempat, dilengkapi sinkronisasi Supabase, dukungan mode offline, serta integrasi bot Telegram.

---

## Fitur Utama

- **Autentikasi:** Login email & password menggunakan Supabase Auth (tanpa pendaftaran publik).
- **Dashboard Ringkasan:** Sapaan harian, statistik jumlah item aktif, tugas terdekat (maks. 15), kerjaan aktif, to-do aktif yang bisa langsung dicentang, dan catatan terbaru.
- **Tugas:** Manajemen tugas kuliah (judul, mata kuliah, tipe Individu/Kelompok, link pengumpulan opsional, deadline tanggal & jam), filter *Belum selesai / Selesai*, indikator sisa hari berwarna, dan kartu berstatus merah saat aktif.
- **Kerjaan:** Manajemen pekerjaan freelance (judul, deskripsi multi-baris opsional, deadline, checklist selesai) dengan kartu berstatus kuning saat aktif.
- **Catatan & To-do:** Satu tab berisi daftar catatan tanpa judul serta daftar to-do dengan input tambah cepat.
- **Mode Terang/Gelap & Cache Offline:** Tema Material 3 (aksen cyan `#06B6D4`) dengan pilihan Terang / Gelap / Sistem, serta penyimpanan cache lokal agar data tetap dapat dibaca saat offline.
- **Setting:** Info akun, pengaturan tema, pintasan ke bot Telegram, hapus cache lokal, versi aplikasi, dan keluar akun.

---

## Teknologi yang Digunakan

- **Mobile App:** Flutter (Dart), Material 3
- **State Management:** `provider`
- **Penyimpanan Lokal:** `shared_preferences`
- **Backend & Database:** Supabase (`supabase_flutter`)
- **Integrasi & Utilitas:** `intl`, `url_launcher`, `package_info_plus`
- **Bot Telegram (Fase 5):** Node.js (Vercel Serverless) di folder `backend/`

---

## Struktur Folder Utama

```text
ingatin-app/
├── assets/icon/                # Aset ikon launcher aplikasi
├── docs/
│   ├── SETUP.md                # Panduan setup environment & troubleshooting
│   └── screenshots/            # Tempat menyimpan screenshot aplikasi
├── lib/
│   ├── main.dart               # Entry point & inisialisasi Supabase/locale/tema
│   ├── app.dart                # MultiProvider, MaterialApp, & AuthGate
│   ├── core/
│   │   ├── config/             # Konfigurasi env & client Supabase
│   │   ├── constants/          # Konstanta bersama
│   │   ├── theme/              # AppTheme (lightTheme & darkTheme)
│   │   ├── utils/              # Util deadline & cache lokal (SharedPreferences)
│   │   └── widgets/            # Widget status bersama (loading, error, empty, offline)
│   ├── features/
│   │   ├── auth/               # data, providers, presentation (LoginPage)
│   │   ├── dashboard/          # presentation (DashboardPage)
│   │   ├── tugas/              # data, providers, presentation
│   │   ├── kerjaan/            # data, providers, presentation
│   │   ├── catatan/            # data, providers, presentation (Catatan & To-do)
│   │   └── setting/            # providers (ThemeProvider), presentation (SettingPage)
│   └── shell/
│       └── main_shell.dart     # Bottom NavigationBar 5 tab dengan IndexedStack
├── supabase/
│   └── schema.sql              # Skema tabel, index, dan policy RLS Supabase
├── backend/                    # Backend bot Telegram (Node.js / Vercel, Fase 5)
├── env.example.json            # Template konfigurasi environment Flutter
└── pubspec.yaml
```

---

## Alur Navigasi

1. Saat aplikasi dibuka, `AuthGate` memeriksa sesi Supabase Auth:
   - Jika belum login, pengguna diarahkan ke **LoginPage**.
   - Jika sudah login, pengguna langsung masuk ke **MainShell** (sesi dipulihkan otomatis).
2. Di dalam **MainShell**, navigasi menggunakan `NavigationBar` (Material 3) di bagian bawah dengan 5 tab berurutan:
   1. **Dashboard**
   2. **Tugas**
   3. **Kerjaan**
   4. **Catatan**
   5. **Setting**

---

## Skema Database Ringkas (Supabase)

Skema lengkap tersedia di [supabase/schema.sql](supabase/schema.sql) dengan 5 tabel:

- `public.tugas` — Daftar tugas kuliah (`id`, `judul`, `matkul`, `tipe`, `link`, `deadline`, `selesai`, `created_at`).
- `public.kerjaan` — Daftar pekerjaan freelance (`id`, `judul`, `deskripsi`, `deadline`, `selesai`, `created_at`).
- `public.notes` — Catatan tanpa judul (`id`, `isi`, `created_at`).
- `public.todos` — Daftar to-do (`id`, `isi`, `selesai`, `created_at`).
- `public.bot_sessions` — State sesi bot Telegram (`chat_id`, `state`, `updated_at`).

**Catatan Row Level Security (RLS):**
- RLS aktif di seluruh 5 tabel.
- Tabel `tugas`, `kerjaan`, `notes`, dan `todos` memiliki policy akses penuh hanya untuk pengguna yang sudah terautentikasi (`authenticated`).
- Tabel `bot_sessions` mengaktifkan RLS tanpa policy publik dan hanya diakses oleh backend menggunakan secret key.

---

## Cara Menjalankan & Build APK

> **Keamanan:** Jangan pernah meng-commit `env.json`, file keystore (`.jks`), `key.properties`, atau API key/secret ke repositori.

### 1. Menjalankan Aplikasi (Debug)

1. Salin `env.example.json` menjadi `env.json` di root proyek, lalu isi nilainya (`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, dan `TELEGRAM_BOT_USERNAME`):
   ```json
   {
     "SUPABASE_URL": "https://your-project.supabase.co",
     "SUPABASE_PUBLISHABLE_KEY": "your-publishable-key",
     "TELEGRAM_BOT_USERNAME": "your_bot_username"
   }
   ```
2. Ambil dependensi Flutter:
   ```powershell
   flutter pub get
   ```
3. Jalankan aplikasi di emulator atau HP Android yang terhubung:
   ```powershell
   flutter run --dart-define-from-file=env.json
   ```

### 2. Build APK Release

```powershell
flutter build apk --release --dart-define-from-file=env.json
```

File APK hasil build berada di `build/app/outputs/flutter-apk/app-release.apk`.

---

## Backend Bot Telegram & Reminder (Vercel)

1. Deploy folder `backend/` ke Vercel dengan **Root Directory** diset ke `backend`.
2. Isi seluruh environment variable sesuai [backend/.env.example](backend/.env.example) (`SUPABASE_URL`, `SUPABASE_SECRET_KEY`, `TELEGRAM_BOT_TOKEN`, `TELEGRAM_CHAT_ID`, `TELEGRAM_WEBHOOK_SECRET`, `CRON_SECRET`).
3. Endpoint utama:
   - `GET /api/health` — Cek status layanan (`{"ok":true}`).
   - `POST /api/telegram` — Webhook bot Telegram (memverifikasi `X-Telegram-Bot-Api-Secret-Token` dan mengunci `TELEGRAM_CHAT_ID` pemilik).
   - `GET`/`POST /api/reminder` — Reminder harian 09:00 WIB via `cron-job.org` (header `Authorization: Bearer <CRON_SECRET>`).
4. Untuk mendaftarkan menu perintah bot secara lokal, jalankan `node backend/scripts/set-commands.js`.

---

## Unduh APK

APK rilis terbaru dapat diunduh melalui halaman [GitHub Releases](https://github.com/laukkkkk/UTP-PRAK-MOBPRO.git/releases).

---

## Screenshot

Screenshot tampilan aplikasi akan ditambahkan di folder `docs/screenshots/`.

---

Panduan setup environment lebih detail dan troubleshooting tersedia di [docs/SETUP.md](docs/SETUP.md).
