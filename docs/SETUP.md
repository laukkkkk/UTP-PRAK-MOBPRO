# Panduan Setup Environment Pengembangan Ingatin

Dokumen ini mencatat versi tool yang terdeteksi di environment pengembangan, cara menjalankan aplikasi Flutter **Ingatin**, cara menjalankan analisis kode dan pengujian, serta catatan troubleshooting singkat.

> **Catatan Keamanan:** Jangan pernah menulis atau meng-commit API key, token, atau secret apa pun ke dalam repositori. Gunakan `env.json` (yang di-gitignore, mengacu pada `env.example.json`) untuk konfigurasi Flutter dan environment variable untuk backend.

---

## 1. Versi Tool yang Terdeteksi

| Tool | Versi | Keterangan |
| :--- | :--- | :--- |
| **Flutter** | `3.50.1` (channel `stable`) | Terpasang di `D:\CODINGAN\flutter` |
| **Dart SDK (Flutter)** | `3.14.0` | Bundled dengan Flutter `3.50.1` (DevTools `2.61.0`) |
| **Dart SDK (PATH)** | `3.1.3` (stable, `windows_x64`) | Terdeteksi dari `dart --version` di PATH |
| **Node.js** | `v26.3.0` | Untuk backend & bot Telegram (Fase 5, folder `backend/`) |
| **npm** | `11.16.0` | Package manager Node.js |
| **GitHub CLI (`gh`)** | `2.95.0` | Untuk pengelolaan issue dan PR |

> **Catatan:** Pastikan `git` sudah tersedia di `PATH` terminal Anda dan `flutter doctor -v` menunjukkan tanda centang hijau untuk **Flutter** dan **Android toolchain** sebelum mulai mengembangkan fitur.

---

## 2. Cara Menjalankan Aplikasi

1. Pastikan file konfigurasi `env.json` sudah dibuat di root proyek berdasarkan `env.example.json` (jangan di-commit).
2. Pastikan minimal satu device Android (HP fisik dengan *USB Debugging* aktif atau emulator Android) terhubung dan terdeteksi:
   ```powershell
   adb devices
   ```
3. Ambil dependensi Flutter (jika belum atau setelah menarik perubahan baru):
   ```powershell
   flutter pub get
   ```
4. Jalankan aplikasi dengan konfigurasi dari `env.json`:
   ```powershell
   flutter run --dart-define-from-file=env.json
   ```

---

## 3. Cara Menjalankan Analyze dan Test

- **Analisis statis kode (`flutter analyze`)** — pastikan hasilnya bersih tanpa error/warning sebelum menyelesaikan setiap issue:
  ```powershell
  flutter analyze
  ```
- **Menjalankan seluruh unit/widget test (`flutter test`)**:
  ```powershell
  flutter test
  ```
- **Menjalankan file test tertentu**:
  ```powershell
  flutter test test/nama_file_test.dart
  ```

---

## 4. Troubleshooting Singkat

### Lisensi Android belum disetujui (`Android license status unknown`)
Jalankan perintah berikut di terminal lalu setujui semua lisensi dengan menekan `y`:
```powershell
flutter doctor --android-licenses
```
Jika muncul error terkait `cmdline-tools` tidak ditemukan, buka **Android Studio → Settings/Preferences → Languages & Frameworks → Android SDK → SDK Tools**, lalu centang dan pasang **Android SDK Command-line Tools (latest)**.

### `adb devices` kosong atau device tidak terdeteksi
- **HP fisik:**
  1. Aktifkan **Developer options** (ketuk *Build number* 7 kali di *Settings → About phone*).
  2. Aktifkan **USB debugging** di *Developer options*.
  3. Gunakan kabel USB yang mendukung transfer data (bukan kabel charger saja), lalu pilih mode **File Transfer / MTP** dan izinkan prompt *Allow USB debugging* di layar HP.
- **Emulator Android:**
  1. Buka **Android Studio → Device Manager** dan jalankan emulator terlebih dahulu.
  2. Jika masih belum muncul, restart ADB server:
     ```powershell
     adb kill-server
     adb start-server
     adb devices
     ```

### Peringatan Visual Studio / Chrome / Windows desktop di `flutter doctor`
Peringatan untuk toolchain Windows desktop, Visual Studio, atau Chrome dapat diabaikan karena target aplikasi **Ingatin** hanya Android. Pastikan bagian **Flutter** dan **Android toolchain** berstatus hijau.
