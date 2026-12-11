# Cakrawala — Marketing & Ticketing App (Flutter + PHP MySQLi + Firebase)

Aplikasi Marketing & Ticketing (Wisata, Event, dan Merchandise) lengkap dengan:
1. **Firebase** — Push Notification (FCM) + Registrasi/Login menggunakan Email & Google Sign-In.
2. **Database MySQLi** — REST API PHP (`mysqli`) dengan 4 tabel (`users`, `tickets`, `orders`, `notifications`).
3. **Admin Dashboard Web (PHP + MySQLi)** — Pantau & kelola pesanan, tiket/produk, pengguna Firebase, dan kirim broadcast notifikasi.
4. **Integrasi Web Pihak Ketiga** — Pembayaran Otomatis (**Midtrans Snap Sandbox** + Simulator), **Google Maps** (Pin Lokasi & Rute), dan **Ekspedisi** (**RajaOngkir** + Simulasi JNE/J&T/SiCepat/E-Ticket).

---

## Struktur Folder

```text
marketing_ticketing_app/
├── assets/images/            # Aset gambar (hero_banner_sky.jpg, promo_bali.jpg, promo_java.jpg)
├── backend/
│   ├── database/schema.sql   # Skema MySQL + data awal (seed)
│   ├── config/db.php         # Koneksi MySQLi
│   ├── config/third_party.php# Konfigurasi API Key Midtrans, RajaOngkir, FCM
│   ├── api/                  # REST API PHP MySQLi (auth_sync, tickets, shipping_cost, create_order, orders, midtrans_webhook, simulate_payment)
│   └── admin/index.php       # Admin Dashboard Web PHP
├── lib/
│   ├── config/app_config.dart
│   ├── models/
│   ├── services/             # firebase_service.dart & api_service.dart
│   ├── screens/              # auth, explore, detail, checkout, orders, profile, home_shell
│   └── main.dart
└── docs/reference/           # File referensi CAKRAWALA_USER.apk
```

---

## Panduan Setup & Menjalankan Project

### 1. Setup Database MySQLi & Backend PHP (XAMPP / Laragon)
1. Nyalakan **Apache** dan **MySQL** di XAMPP atau Laragon.
2. Buka **phpMyAdmin** (`http://localhost/phpmyadmin`), klik **Import**, lalu pilih file:
   `backend/database/schema.sql`
   (Database `marketing_ticketing_db` beserta tabel dan data contoh akan otomatis dibuat).
3. Salin seluruh isi folder `backend/` ke:
   - XAMPP: `C:\xampp\htdocs\marketing_ticketing\`
   - Laragon: `C:\laragon\www\marketing_ticketing\`
4. Cek **Admin Dashboard Web** di browser:
   `http://localhost/marketing_ticketing/admin/index.php`

### 2. Hubungkan Firebase (Push Notification, Email & Google Sign-In)
1. Buka [Firebase Console](https://console.firebase.google.com/), buat project baru, lalu tambahkan aplikasi **Android** dengan Application ID:
   `com.example.marketing_ticketing_app`
2. Unduh `google-services.json` dan letakkan di:
   `android/app/google-services.json`
   *(Gradle di `android/app/build.gradle.kts` sudah dikonfigurasi otomatis mendeteksi file ini).*
3. Di Firebase Console → **Authentication** → **Sign-in method**, aktifkan:
   - **Email/Password**
   - **Google** (masukkan juga SHA-1 debug key Android agar Google Sign-In berjalan di perangkat Android).
4. Untuk tes **Push Notification (FCM)**:
   - Jalankan aplikasi → buka tab **Profil** → salin **FCM Token**.
   - Buka Firebase Console → **Messaging** → **Send test message** → tempel FCM Token.
   - *(Jika `google-services.json` belum dipasang, aplikasi otomatis berjalan dalam **Mode Demo** sehingga semua alur tetap dapat diuji).*

### 3. Konfigurasi Integrasi Pihak Ketiga (Opsional untuk Mode Live)
Buka `backend/config/third_party.php` dan isi API key Anda:
- **Midtrans Sandbox:** Isi `MIDTRANS_SERVER_KEY` dan `MIDTRANS_CLIENT_KEY` dari [dashboard.sandbox.midtrans.com](https://dashboard.sandbox.midtrans.com). Arahkan Payment Notification URL ke `/api/midtrans_webhook.php`.
- **RajaOngkir (Ekspedisi):** Isi `RAJAONGKIR_API_KEY` dari [rajaongkir.com](https://rajaongkir.com).
- **Google Maps:** Sudah langsung terintegrasi melalui tautan pin lokasi & petunjuk arah Google Maps di setiap halaman detail tiket.

> **Catatan:** Jika API key Midtrans/RajaOngkir masih kosong, backend otomatis menggunakan **Mode Simulasi** (termasuk halaman simulasi pembayaran 1-klik yang langsung memperbarui status pesanan di MySQLi menjadi `PAID`).

### 4. Jalankan Aplikasi Flutter
```bash
flutter pub get
flutter run
```
* Jika memakai **HP Android fisik**, ubah Base URL Server PHP di menu **Profil & Pengaturan** menjadi IP Wi-Fi laptop Anda (contoh: `http://192.168.1.10/marketing_ticketing`).
* Jika ingin build di **Windows Desktop**, aktifkan **Developer Mode** di Windows Settings (`start ms-settings:developers`).
