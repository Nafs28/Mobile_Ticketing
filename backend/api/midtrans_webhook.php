<?php
/**
 * POST /api/midtrans_webhook.php
 * Callback otomatis dari Midtrans untuk memperbarui status pembayaran di MySQLi.
 */
require_once __DIR__ . '/../config/db.php';
require_once __DIR__ . '/../config/third_party.php';

$input = init_api();

$orderId           = trim((string)($input['order_id'] ?? ''));
$statusCode        = (string)($input['status_code'] ?? '');
$grossAmount       = (string)($input['gross_amount'] ?? '');
$signatureKey      = (string)($input['signature_key'] ?? '');
$transactionStatus = strtolower((string)($input['transaction_status'] ?? ''));

if ($orderId === '') {
    json_response(['success' => false, 'message' => 'order_id kosong.'], 400);
}

// Verifikasi signature Midtrans jika server key dikonfigurasi
if (MIDTRANS_SERVER_KEY !== '') {
    $expectedSignature = hash('sha512', $orderId . $statusCode . $grossAmount . MIDTRANS_SERVER_KEY);
    if (!hash_equals($expectedSignature, $signatureKey)) {
        json_response(['success' => false, 'message' => 'Signature tidak valid.'], 403);
    }
}

$newStatus = 'pending';
if (in_array($transactionStatus, ['capture', 'settlement'], true)) {
    $newStatus = 'paid';
} elseif (in_array($transactionStatus, ['deny', 'cancel'], true)) {
    $newStatus = 'failed';
} elseif ($transactionStatus === 'expire') {
    $newStatus = 'expired';
}

$stmt = $conn->prepare('UPDATE orders SET payment_status = ? WHERE order_code = ?');
$stmt->bind_param('ss', $newStatus, $orderId);
$stmt->execute();
$affected = $stmt->affected_rows;
$stmt->close();

json_response([
    'success'        => true,
    'order_code'     => $orderId,
    'payment_status' => $newStatus,
    'updated_rows'   => $affected,
]);
