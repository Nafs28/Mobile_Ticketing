-- Database Schema for Cakrawala Marketing & Ticketing App
-- Compatible with MySQL / MariaDB (XAMPP, Laragon, dll.)

CREATE DATABASE IF NOT EXISTS marketing_ticketing_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE marketing_ticketing_db;

-- 1. Tabel Users (sinkron dengan Firebase Auth: Email & Google + FCM Token)
CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  firebase_uid VARCHAR(128) UNIQUE DEFAULT NULL,
  name VARCHAR(120) NOT NULL,
  email VARCHAR(150) UNIQUE NOT NULL,
  phone VARCHAR(30) DEFAULT NULL,
  auth_provider ENUM('email', 'google') DEFAULT 'email',
  fcm_token TEXT DEFAULT NULL,
  role ENUM('user', 'admin') DEFAULT 'user',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 2. Tabel Tickets (Paket Wisata, Event, & Merchandise)
CREATE TABLE IF NOT EXISTS tickets (
  id INT AUTO_INCREMENT PRIMARY KEY,
  code VARCHAR(32) UNIQUE NOT NULL,
  title VARCHAR(180) NOT NULL,
  category ENUM('wisata', 'event', 'merchandise') DEFAULT 'wisata',
  location_name VARCHAR(150) NOT NULL,
  latitude DECIMAL(10, 7) NOT NULL,
  longitude DECIMAL(10, 7) NOT NULL,
  price INT NOT NULL,
  weight_gram INT NOT NULL DEFAULT 200,
  stock INT NOT NULL DEFAULT 100,
  image_asset VARCHAR(255) NOT NULL,
  description TEXT,
  is_featured TINYINT(1) DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- 3. Tabel Orders (Transaksi Tiket, Ongkir Ekspedisi, & Pembayaran Otomatis Midtrans)
CREATE TABLE IF NOT EXISTS orders (
  id INT AUTO_INCREMENT PRIMARY KEY,
  order_code VARCHAR(40) UNIQUE NOT NULL,
  user_id INT NOT NULL,
  ticket_id INT NOT NULL,
  qty INT NOT NULL DEFAULT 1,
  subtotal INT NOT NULL,
  courier_code VARCHAR(30) DEFAULT 'eticket',
  courier_service VARCHAR(60) DEFAULT 'Instant Digital',
  destination_city VARCHAR(120) DEFAULT NULL,
  shipping_address TEXT DEFAULT NULL,
  shipping_cost INT NOT NULL DEFAULT 0,
  total_amount INT NOT NULL,
  payment_status ENUM('pending', 'paid', 'failed', 'expired') DEFAULT 'pending',
  payment_method VARCHAR(50) DEFAULT 'midtrans_snap',
  payment_url TEXT DEFAULT NULL,
  midtrans_token VARCHAR(255) DEFAULT NULL,
  tracking_number VARCHAR(80) DEFAULT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_orders_user FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  CONSTRAINT fk_orders_ticket FOREIGN KEY (ticket_id) REFERENCES tickets(id) ON DELETE RESTRICT
) ENGINE=InnoDB;

-- 4. Tabel Notifications (Log Push Notification FCM dari Admin)
CREATE TABLE IF NOT EXISTS notifications (
  id INT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(150) NOT NULL,
  body TEXT NOT NULL,
  target_user_id INT DEFAULT NULL,
  status VARCHAR(40) DEFAULT 'sent',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_notif_user FOREIGN KEY (target_user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

-- ==========================================
-- SEED DATA AWAL
-- ==========================================

INSERT IGNORE INTO users (firebase_uid, name, email, phone, auth_provider, role) VALUES
('admin-seed-001', 'Admin Cakrawala', 'admin@cakrawala.id', '081200000001', 'email', 'admin'),
('user-seed-001', 'Budi Santoso', 'budi@example.com', '081234567890', 'google', 'user');

INSERT IGNORE INTO tickets (code, title, category, location_name, latitude, longitude, price, weight_gram, stock, image_asset, description, is_featured) VALUES
('TKT-SKY-01', 'Cakrawala Sky Festival 2026', 'event', 'Gelora Bung Karno, Jakarta', -6.2185701, 106.8024834, 350000, 150, 250, 'assets/images/hero_banner_sky.jpg', 'Festival musik & pameran wisata terbesar tahun ini. Termasuk wristband fisik atau e-ticket dan akses seluruh panggung.', 1),
('TKT-BAL-02', 'Bali Nusa Penida & Ubud Escape 3H2M', 'wisata', 'Pantai Kelingking, Nusa Penida, Bali', -8.7509662, 115.4737158, 1850000, 300, 45, 'assets/images/promo_bali.jpg', 'Paket wisata populer Bali mencakup fast boat Nusa Penida, tur Ubud, dokumentasi, dan welcome kit eksklusif.', 1),
('TKT-JAV-03', 'Explore Java: Bromo Sunrise & Borobudur', 'wisata', 'Gunung Bromo, Probolinggo, Jawa Timur', -7.9424936, 112.9530122, 1250000, 300, 60, 'assets/images/promo_java.jpg', 'Perjalanan menikmati matahari terbit Gunung Bromo dengan Jeep 4x4 dan kunjungan heritage Candi Borobudur.', 1),
('MRC-CKR-04', 'Cakrawala Official Travel Merch Kit', 'merchandise', 'Warehouse Cakrawala, Bandung', -6.9174639, 107.6191228, 225000, 650, 120, 'assets/images/hero_banner_sky.jpg', 'Paket merchandise resmi berisi totebag kanvas, tumbler stainless, lanyard tiket, dan stiker edisi terbatas. Dikirim via ekspedisi.', 0);

INSERT IGNORE INTO orders (order_code, user_id, ticket_id, qty, subtotal, courier_code, courier_service, destination_city, shipping_address, shipping_cost, total_amount, payment_status, payment_method, tracking_number) VALUES
('CKR-20261211-0001', 2, 2, 1, 1850000, 'jne', 'REG (2-3 Hari)', 'Jakarta Selatan', 'Jl. Sudirman No. 45, Jakarta Selatan', 22000, 1872000, 'paid', 'midtrans_snap', 'JNE8829104412');

INSERT IGNORE INTO notifications (title, body, target_user_id, status) VALUES
('Promo Akhir Tahun Cakrawala!', 'Dapatkan diskon hingga 25% untuk paket Bali & Bromo khusus minggu ini.', NULL, 'sent');
