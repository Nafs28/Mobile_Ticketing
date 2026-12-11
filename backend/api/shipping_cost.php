<?php
/**
 * POST /api/shipping_cost.php
 * Integrasi Pihak Ketiga: Cek Ongkir Ekspedisi (RajaOngkir + Mode Simulasi Fallback).
 * Input JSON: { destination_city_id, destination_city, weight_gram, courier }
 */
require_once __DIR__ . '/../config/db.php';
require_once __DIR__ . '/../config/third_party.php';

$input = init_api();

$destinationId   = trim((string)($input['destination_city_id'] ?? '153')); // default Jakarta Selatan
$destinationName = trim((string)($input['destination_city'] ?? 'Jakarta Selatan'));
$weightGram      = max(100, (int)($input['weight_gram'] ?? 300));
$courier         = strtolower(trim((string)($input['courier'] ?? 'jne')));

$mode = 'simulation';
$services = [];

// 1. Jika RAJAONGKIR_API_KEY diisi, panggil RajaOngkir Live API
if (RAJAONGKIR_API_KEY !== '' && in_array($courier, ['jne', 'pos', 'tiki'], true)) {
    $ch = curl_init(RAJAONGKIR_COST_URL);
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_POST           => true,
        CURLOPT_TIMEOUT        => 12,
        CURLOPT_HTTPHEADER     => [
            'content-type: application/x-www-form-urlencoded',
            'key: ' . RAJAONGKIR_API_KEY,
        ],
        CURLOPT_POSTFIELDS => http_build_query([
            'origin'      => RAJAONGKIR_ORIGIN_CITY_ID,
            'destination' => $destinationId,
            'weight'      => $weightGram,
            'courier'     => $courier,
        ]),
    ]);
    $rawResp = curl_exec($ch);
    $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);

    if ($rawResp && $httpCode === 200) {
        $parsed = json_decode($rawResp, true);
        $costs = $parsed['rajaongkir']['results'][0]['costs'] ?? [];
        if (!empty($costs)) {
            $mode = 'live_rajaongkir';
            foreach ($costs as $c) {
                $detail = $c['cost'][0] ?? [];
                $services[] = [
                    'courier_code' => strtoupper($courier),
                    'service'      => $c['service'] ?? 'REG',
                    'description'  => $c['description'] ?? '',
                    'cost'         => (int)($detail['value'] ?? 0),
                    'etd'          => ($detail['etd'] ?? '2-3') . ' Hari',
                ];
            }
        }
    }
}

// 2. Fallback simulasi realistis jika API key belum diisi atau kurir non-starter
if (empty($services)) {
    $weightKg = max(1, (int)ceil($weightGram / 1000));
    // Faktor jarak sederhana berdasarkan kota tujuan
    $cityMultiplier = 1.0;
    $cityLower = strtolower($destinationName);
    if (strpos($cityLower, 'bali') !== false || strpos($cityLower, 'denpasar') !== false) {
        $cityMultiplier = 1.5;
    } elseif (strpos($cityLower, 'surabaya') !== false || strpos($cityLower, 'malang') !== false) {
        $cityMultiplier = 1.3;
    } elseif (strpos($cityLower, 'makassar') !== false || strpos($cityLower, 'medan') !== false) {
        $cityMultiplier = 1.8;
    } elseif (strpos($cityLower, 'bandung') !== false) {
        $cityMultiplier = 0.9;
    }

    $services = [
        [
            'courier_code' => 'ETICKET',
            'service'      => 'E-Ticket Instant',
            'description'  => 'Dikirim instan ke email & aplikasi (tanpa pengiriman fisik)',
            'cost'         => 0,
            'etd'          => 'Instan',
        ],
        [
            'courier_code' => 'JNE',
            'service'      => 'REG',
            'description'  => 'Layanan Reguler (Tiket Fisik / Merch Kit)',
            'cost'         => (int)round(18000 * $weightKg * $cityMultiplier / 1000) * 1000,
            'etd'          => '2-3 Hari',
        ],
        [
            'courier_code' => 'JNE',
            'service'      => 'YES',
            'description'  => 'Yakin Esok Sampai',
            'cost'         => (int)round(32000 * $weightKg * $cityMultiplier / 1000) * 1000,
            'etd'          => '1 Hari',
        ],
        [
            'courier_code' => 'JNT',
            'service'      => 'EZ',
            'description'  => 'J&T Express Reguler',
            'cost'         => (int)round(19000 * $weightKg * $cityMultiplier / 1000) * 1000,
            'etd'          => '2-3 Hari',
        ],
        [
            'courier_code' => 'SICEPAT',
            'service'      => 'BEST',
            'description'  => 'Besok Sampai Tujuan',
            'cost'         => (int)round(28000 * $weightKg * $cityMultiplier / 1000) * 1000,
            'etd'          => '1-2 Hari',
        ],
    ];
}

json_response([
    'success'     => true,
    'mode'        => $mode,
    'destination' => $destinationName,
    'weight_gram' => $weightGram,
    'services'    => $services,
]);
