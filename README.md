# 📦 Aplikasi Sewa Barang (Rental Management App)

**Aplikasi Sewa Barang** adalah aplikasi mobile berbasis **Flutter** dan **Firebase** yang dirancang untuk mempermudah proses persewaan barang online, pengelolaan katalog persewaan, transaksi peminjaman/penyewaan, serta manajemen inventaris.

---

## ✨ Fitur Utama

- 🔐 **Autentikasi Pengguna**: Login & Registrasi pengguna berbasis Firebase Authentication.
- 📦 **Katalog Barang**: Menampilkan daftar barang yang siap disewa beserta detail harga, stok, dan deskripsi.
- 🗓️ **Pemesanan & Transaksi Sewa**: Pengajuan sewa barang berdasarkan durasi atau tanggal tertentu.
- 📊 **Manajemen Status Sewa**: Pelacakan status barang (Disewa, Dikembalikan, Terlambat).
- ☁️ **Real-time Database**: Sinkronisasi data barang & transaksi secara otomatis via Firebase Cloud Firestore.

---

## 🛠️ Teknologi yang Digunakan

- **Framework**: [Flutter](https://flutter.dev/) (Dart)
- **Backend & Database**: [Firebase](https://firebase.google.com/) (Firestore, Auth, Storage)
- **Platform Support**: Android, iOS, & Web

---

## 📁 Struktur Folder Proyek

```text
aplikasi_sewa_barang/
├── lib/                      # Kode Sumber Flutter (Screens, Models, Services, Widgets)
├── android/                  # Konfigurasi Build Android
├── ios/                      # Konfigurasi Build iOS
├── web/                      # Konfigurasi Build Web
├── firebase.json             # Konfigurasi layanan Firebase
├── pubspec.yaml              # Dependensi pustaka Flutter
└── README.md                 # Dokumentasi proyek

🚀 Cara Menjalankan Project
1. Prasyarat
Flutter SDK (v3.0.0 atau yang terbaru)
Android Studio / VS Code dengan ekstensi Flutter & Dart
Emulator Android / Perangkat Fisik (Aktifkan USB Debugging)
2. Clone Repository
bash
git clone https://github.com/avnn1/aplikasi_sewa_barang.git
cd aplikasi_sewa_barang
3. Install Dependensi Flutter
bash
flutter pub get
4. Konfigurasi Firebase (Jika Memperbarui Backend)
Pastikan file konfigurasi Firebase (google-services.json di folder android/app/ atau firebase_options.dart) sudah dikonfigurasi sesuai dengan proyek Firebase Anda.

5. Jalankan Aplikasi
bash
flutter run
