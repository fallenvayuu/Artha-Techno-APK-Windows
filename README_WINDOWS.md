# CV Artha Techno — Versi Windows (.exe)

Aplikasi tracking proses servis barang diterima dan alarm jadwal selesai untuk **CV Artha Techno** pada **Windows 10/11 (64-bit)**, sinkron real-time dengan aplikasi Android melalui Firebase Firestore (`aplikasi-artha-techno`).

## Cara Instalasi (Disarankan)

1. Unduh **`CV-Artha-Techno-Windows-Setup-v1.0.0.exe`** dari halaman **Releases**.
2. Jalankan installer (tidak memerlukan hak administrator).
3. Shortcut **CV Artha Techno** otomatis dibuat di Desktop & Start Menu, lengkap dengan seluruh file `.dll` dan folder `data/`.

## Versi Portable (Tanpa Installer)

1. Unduh **`CV-Artha-Techno-Windows-v1.0.0-portable.zip`** dari halaman **Releases**.
2. **Ekstrak seluruh isi folder ZIP** ke satu folder tetap (mis. `C:\Apps\CV Artha Techno`).
3. **Penting:** Jangan memindahkan hanya file `cv_artha_techno_stok.exe` ke Desktop — file `.exe` membutuhkan seluruh `.dll` dan folder `data/` di folder yang sama. Gunakan **Send to → Desktop (create shortcut)** atau jalankan `Buat Shortcut Desktop.bat`.

## Fitur Utama Versi Windows

- Login PIN (`Admin` / `Karyawan`) dengan dukungan keyboard fisik (`0–9`, numpad, `Backspace`, `Enter`, `Esc`).
- Tampilan layar lebar (sidebar kiri permanen + tabel `DataTable` daftar servis & laporan).
- Sinkronisasi real-time dengan aplikasi Android lewat Firestore yang sama (database lokal Drift/SQLite tetap offline-first dan **tidak pernah dihapus**).
- Ekspor laporan **Excel (`.xlsx`)** dan **PDF (`.pdf`)** via dialog **Save As**.
- **Pop-up Alarm "DANGER"**:
  - Mengikuti aturan di `lib/core/utils/service_alarm_helper.dart` (cek 2–3 hari, pengerjaan 7 hari, pengambilan 1 bulan).
  - Dicek sekali saat aplikasi dibuka, tiap **30 detik**, dan reaktif setiap ada perubahan data/Firestore.
  - Jendela otomatis naik ke depan (*always on top*), walau sedang di-minimize atau tersembunyi di system tray.
  - Latar merah berdenyut, ikon bahaya, suara sirene berulang (`alarm_danger.wav`).
  - Menampilkan kode servis, nama & HP pelanggan, unit, status, dan lama keterlambatan (digabung dalam satu daftar bila lebih dari satu alarm).
  - Tombol **Lihat Detail** dan **Ingatkan 1 Jam Lagi**.
  - Berhenti otomatis saat status servis berubah ke **Sudah Diambil** atau **Cancel**.
- Tombol **X** menyembunyikan aplikasi ke **system tray** (keluar penuh melalui menu klik kanan ikon tray → *Keluar Aplikasi*).
- **Auto-start** saat Windows menyala (`--minimized`, dapat di-toggle di **Pengaturan**).

## Catatan Teknis & Risiko Firebase Windows

- Plugin **`flutter_local_notifications`** (`18.0.1`) dan **`open_filex`** (`4.7.0`) tidak mendukung Windows (di-guard `Platform.isAndroid`; alarm Windows memakai jendela pop-up DANGER native).
- Plugin **`firebase_core`** & **`cloud_firestore`** di Windows masih berstatus **dev/testing** (bukan SLA produksi resmi). Sebagai mitigasi, `persistenceEnabled` Firestore disetel `false` di Windows sementara database lokal Drift/SQLite tetap menjadi penyimpanan utama offline-first.
- `window_manager` dan `tray_manager` dipin pada seri `0.5.x` agar tidak menarik C++ build hook `cnativeapi` ke build Android.

## Build dari Source

Prasyarat:
- Flutter SDK (`3.47.x` atau kompatibel)
- Windows **Developer Mode** aktif (`start ms-settings:developers`)
- **Visual Studio 2022 / Build Tools** dengan workload **Desktop development with C++**

```powershell
flutter pub get
flutter build windows --release
```

Output build berada di `build\windows\x64\runner\Release\`.
