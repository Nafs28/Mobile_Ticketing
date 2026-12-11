<?php
/**
 * GET /api/orders.php
 * Mengambil riwayat pesanan user berdasarkan ?user_id= atau ?firebase_uid= (atau semua jika kosong).
 */
require_once __DIR__ . '/../config/db.php';

init_api();

$userId      = (int)($_GET['user_id'] ?? 0);
$firebaseUid = trim((string)($_GET['firebase_uid'] ?? ''));

$sql = 'SELECT o.*, t.title AS ticket_title, t.location_name, t.image_asset, u.name AS customer_name, u.email AS customer_email
        FROM orders o
        JOIN tickets t ON t.id = o.ticket_id
        JOIN users u ON u.id = o.user_id
        WHERE 1=1';
$params = [];
$types  = '';

if ($userId > 0) {
    $sql .= ' AND o.user_id = ?';
    $params[] = $userId;
    $types .= 'i';
} elseif ($firebaseUid !== '') {
    $sql .= ' AND u.firebase_uid = ?';
    $params[] = $firebaseUid;
    $types .= 's';
}

$sql .= ' ORDER BY o.created_at DESC';

$stmt = $conn->prepare($sql);
if ($types !== '') {
    $stmt->bind_param($types, ...$params);
}
$stmt->execute();
$result = $stmt->get_result();

$orders = [];
while ($row = $result->fetch_assoc()) {
    $row['id']            = (int)$row['id'];
    $row['user_id']       = (int)$row['user_id'];
    $row['ticket_id']     = (int)$row['ticket_id'];
    $row['qty']           = (int)$row['qty'];
    $row['subtotal']      = (int)$row['subtotal'];
    $row['shipping_cost'] = (int)$row['shipping_cost'];
    $row['total_amount']  = (int)$row['total_amount'];
    $orders[] = $row;
}
$stmt->close();

json_response([
    'success' => true,
    'count'   => count($orders),
    'data'    => $orders,
]);
