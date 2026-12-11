<?php
/**
 * Konfigurasi Integrasi Pihak Ketiga (Poin 4 & Poin 1):
 * - Midtrans (Pembayaran Otomatis - Sandbox)
 * - RajaOngkir (Cek Ongkir Ekspedisi)
 * - Firebase Cloud Messaging (Push Notification)
 *
 * Jika API key masih kosong, backend otomatis berjalan dalam mode SIMULASI
 * sehingga seluruh alur aplikasi tetap bisa didemokan secara penuh.
 */

// 1. Midtrans Sandbox (https://dashboard.sandbox.midtrans.com)
define('MIDTRANS_SERVER_KEY', getenv('MIDTRANS_SERVER_KEY') ?: '');
define('MIDTRANS_CLIENT_KEY', getenv('MIDTRANS_CLIENT_KEY') ?: '');
define('MIDTRANS_IS_PRODUCTION', false);
define(
    'MIDTRANS_SNAP_URL',
    MIDTRANS_IS_PRODUCTION
        ? 'https://app.midtrans.com/snap/v1/transactions'
        : 'https://app.sandbox.midtrans.com/snap/v1/transactions'
);

// 2. RajaOngkir / Ekspedisi (https://rajaongkir.com)
define('RAJAONGKIR_API_KEY', getenv('RAJAONGKIR_API_KEY') ?: '');
define('RAJAONGKIR_COST_URL', 'https://api.rajaongkir.com/starter/cost');
// Origin default: 152 (Jakarta Pusat)
define('RAJAONGKIR_ORIGIN_CITY_ID', '152');

// 3. Firebase Cloud Messaging Legacy/HTTP v1 (opsional untuk push langsung dari Admin Web)
define('FCM_SERVER_KEY', getenv('FCM_SERVER_KEY') ?: '');
