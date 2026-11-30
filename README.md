# Ingatin

Aplikasi mobile **Ingatin** berbasis Flutter dengan backend Supabase.

## Cara Menjalankan Aplikasi

1. Salin `env.example.json` menjadi `env.json` di root proyek, lalu isi nilainya (`SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY`, dan `TELEGRAM_BOT_USERNAME`). **Jangan pernah meng-commit `env.json`.**
2. Ambil dependensi Flutter:
   ```powershell
   flutter pub get
   ```
3. Jalankan aplikasi dengan konfigurasi dari `env.json`:
   ```powershell
   flutter run --dart-define-from-file=env.json
   ```

Panduan setup lengkap dan troubleshooting tersedia di [docs/SETUP.md](docs/SETUP.md).
