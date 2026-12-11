<?php
/**
 * POST /api/create_order.php
 * Membuat pesanan di MySQLi + membuat link pembayaran otomatis Midtrans Snap
 * (atau halaman simulasi pembayaran otomatis jika MIDTRANS_SERVER_KEY belum diisi).
 */
require_once __DIR__ . '/../config/db.php';
require_once __DIR__ . '/../config/third_party.php';

$input = init_api();

$userId          = (int)($input['user_id'] ?? 0);
$firebaseUid     = trim((string)($input['firebase_uid'] ?? ''));
$customerName    = trim((string)($input['customer_name'] ?? 'Pengguna Cakrawala'));
$customerEmail   = trim((string)($input['customer_email'] ?? 'guest@cakrawala.id'));
$ticketId        = (int)($input['ticket_id'] ?? 0);
$qty             = max(1, (int)($input['qty'] ?? 1));
$courierCode     = strtoupper(trim((string)($input['courier_code'] ?? 'ETICKET')));
$courierService  = trim((string)($input['courier_service'] ?? 'E-Ticket Instant'));
$destinationCity = trim((string)($input['destination_city'] ?? ''));
$shippingAddress = trim((string)($input['shipping_address'] ?? ''));
$shippingCost    = max(0, (int)($input['shipping_cost'] ?? 0));

if ($ticketId <= 0) {
    json_response(['success' => false, 'message' => 'ticket_id wajib diisi.'], 400);
}

// Cari user berdasarkan user_id atau firebase_uid, atau buat otomatis jika guest
if ($userId <= 0 && $firebaseUid !== '') {
    $uStmt = $conn->prepare('SELECT id, name, email FROM users WHERE firebase_uid = ? LIMIT 1');
    $uStmt->bind_param('s', $firebaseUid);
    $uStmt->execute();
    $uRow = $uStmt->get_result()->fetch_assoc();
    $uStmt->close();
    if ($uRow) {
        $userId = (int)$uRow['id'];
        $customerName = $uRow['name'];
        $customerEmail = $uRow['email'];
    }
}

if ($userId <= 0) {
    // Fallback pastikan ada user di tabel users
    $uStmt = $conn->prepare('SELECT id, name, email FROM users WHERE email = ? LIMIT 1');
    $uStmt->bind_param('s', $customerEmail);
    $uStmt->execute();
    $uRow = $uStmt->get_result()->fetch_assoc();
    $uStmt->close();
    if ($uRow) {
        $userId = (int)$uRow['id'];
    } else {
        $autoUid = $firebaseUid !== '' ? $firebaseUid : 'guest-' . md5($customerEmail);
        $insU = $conn->prepare('INSERT INTO users (firebase_uid, name, email, auth_provider) VALUES (?, ?, ?, "email")');
        $insU->bind_param('sss', $autoUid, $customerName, $customerEmail);
        $insU->execute();
        $userId = (int)$insU->insert_id;
        $insU->close();
    }
}

// Ambil data tiket
$tStmt = $conn->prepare('SELECT id, code, title, price, stock FROM tickets WHERE id = ? LIMIT 1');
$tStmt->bind_param('i', $ticketId);
$tStmt->execute();
$ticket = $tStmt->get_result()->fetch_assoc();
$tStmt->close();

if (!$ticket) {
    json_response(['success' => false, 'message' => 'Tiket tidak ditemukan.'], 404);
}

if ((int)$ticket['stock'] < $qty) {
    json_response(['success' => false, 'message' => 'Stok tiket tidak mencukupi.'], 400);
}

$subtotal    = (int)$ticket['price'] * $qty;
$totalAmount = $subtotal + $shippingCost;
$orderCode   = 'CKR-' . date('YmdHis') . '-' . str_pad((string)random_int(100, 999), 3, '0', STR_PAD_LEFT);
$trackingNo  = $courierCode === 'ETICKET'
    ? 'ETKT-' . strtoupper(substr(md5($orderCode), 0, 8))
    : $courierCode . random_int(1000000000, 9999999999);

$paymentMode   = 'simulation';
$midtransToken = null;
$paymentUrl    = current_base_url() . '/api/simulate_payment.php?order_code=' . urlencode($orderCode);

// Integrasi Midtrans Snap Sandbox jika MIDTRANS_SERVER_KEY tersedia
if (MIDTRANS_SERVER_KEY !== '') {
    $payload = [
        'transaction_details' => [
            'order_id'     => $orderCode,
            'gross_amount' => $totalAmount,
        ],
        'item_details' => [
            [
                'id'       => $ticket['code'],
                'price'    => (int)$ticket['price'],
                'quantity' => $qty,
                'name'     => substr($ticket['title'], 0, 50),
            ],
        ],
        'customer_details' => [
            'first_name' => $customerName,
            'email'      => $customerEmail,
        ],
    ];

    if ($shippingCost > 0) {
        $payload['item_details'][] = [
            'id'       => 'SHIP-' . $courierCode,
            'price'    => $shippingCost,
            'quantity' => 1,
            'name'     => substr("Ongkir $courierCode $courierService", 0, 50),
        ];
    }

    $ch = curl_init(MIDTRANS_SNAP_URL);
    curl_setopt_array($ch, [
        CURLOPT_RETURNTRANSFER => true,
        CURLOPT_POST           => true,
        CURLOPT_TIMEOUT        => 15,
        CURLOPT_HTTPHEADER     => [
            'Accept: application/json',
            'Content-Type: application/json',
            'Authorization: Basic ' . base64_encode(MIDTRANS_SERVER_KEY . ':'),
        ],
        CURLOPT_POSTFIELDS => json_encode($payload),
    ]);
    $resp = curl_exec($ch);
    $code = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    curl_close($ch);

    if ($resp && ($code === 200 || $code === 201)) {
        $snap = json_decode($resp, true);
        if (!empty($snap['redirect_url'])) {
            $paymentMode   = 'midtrans_sandbox';
            $midtransToken = $snap['token'] ?? null;
            $paymentUrl    = $snap['redirect_url'];
        }
    }
}

// Simpan order ke MySQLi & kurangi stok
$ins = $conn->prepare(
    'INSERT INTO orders (order_code, user_id, ticket_id, qty, subtotal, courier_code, courier_service, destination_city, shipping_address, shipping_cost, total_amount, payment_status, payment_method, payment_url, midtrans_token, tracking_number)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, "pending", ?, ?, ?, ?)'
);
$paymentMethod = $paymentMode === 'midtrans_sandbox' ? 'midtrans_snap' : 'midtrans_simulasi';
$ins->bind_param(
    'siiiissssiissss',
    $orderCode,
    $userId,
    $ticketId,
    $qty,
    $subtotal,
    $courierCode,
    $courierService,
    $destinationCity,
    $shippingAddress,
    $shippingCost,
    $totalAmount,
    $paymentMethod,
    $paymentUrl,
    $midtransToken,
    $trackingNo
);
$ins->execute();
$orderId = (int)$ins->insert_id;
$ins->close();

$updStock = $conn->prepare('UPDATE tickets SET stock = GREATEST(0, stock - ?) WHERE id = ?');
$updStock->bind_param('ii', $qty, $ticketId);
$updStock->execute();
$updStock->close();

json_response([
    'success'      => true,
    'message'      => 'Order berhasil dibuat.',
    'payment_mode' => $paymentMode,
    'data'         => [
        'id'              => $orderId,
        'order_code'      => $orderCode,
        'ticket_title'    => $ticket['title'],
        'qty'             => $qty,
        'subtotal'        => $subtotal,
        'shipping_cost'   => $shippingCost,
        'total_amount'    => $totalAmount,
        'payment_status'  => 'pending',
        'payment_url'     => $paymentUrl,
        'midtrans_token'  => $midtransToken,
        'tracking_number' => $trackingNo,
    ],
], 201);
