<?php
/**
 * POST /api/auth_sync.php
 * Sinkronisasi akun Firebase Auth (Email / Google) + FCM Token ke database MySQLi.
 */
require_once __DIR__ . '/../config/db.php';

$input = init_api();

$firebaseUid  = trim((string)($input['firebase_uid'] ?? ''));
$name         = trim((string)($input['name'] ?? 'Pengguna Cakrawala'));
$email        = trim((string)($input['email'] ?? ''));
$phone        = trim((string)($input['phone'] ?? ''));
$authProvider = ($input['auth_provider'] ?? 'email') === 'google' ? 'google' : 'email';
$fcmToken     = isset($input['fcm_token']) ? trim((string)$input['fcm_token']) : null;

if ($email === '') {
    json_response(['success' => false, 'message' => 'Email wajib diisi.'], 400);
}

if ($firebaseUid === '') {
    $firebaseUid = 'local-' . md5(strtolower($email));
}

// Cek apakah user sudah ada berdasarkan firebase_uid atau email
$stmt = $conn->prepare('SELECT id, firebase_uid, name, email, phone, auth_provider, fcm_token, role FROM users WHERE firebase_uid = ? OR email = ? LIMIT 1');
$stmt->bind_param('ss', $firebaseUid, $email);
$stmt->execute();
$existing = $stmt->get_result()->fetch_assoc();
$stmt->close();

if ($existing) {
    $userId = (int)$existing['id'];
    $newToken = ($fcmToken !== null && $fcmToken !== '') ? $fcmToken : $existing['fcm_token'];
    $newPhone = $phone !== '' ? $phone : $existing['phone'];
    $newName  = $name !== '' ? $name : $existing['name'];

    $upd = $conn->prepare('UPDATE users SET firebase_uid = ?, name = ?, phone = ?, auth_provider = ?, fcm_token = ? WHERE id = ?');
    $upd->bind_param('sssssi', $firebaseUid, $newName, $newPhone, $authProvider, $newToken, $userId);
    $upd->execute();
    $upd->close();
} else {
    $ins = $conn->prepare('INSERT INTO users (firebase_uid, name, email, phone, auth_provider, fcm_token) VALUES (?, ?, ?, ?, ?, ?)');
    $ins->bind_param('ssssss', $firebaseUid, $name, $email, $phone, $authProvider, $fcmToken);
    $ins->execute();
    $userId = (int)$ins->insert_id;
    $ins->close();
}

$get = $conn->prepare('SELECT id, firebase_uid, name, email, phone, auth_provider, fcm_token, role, created_at FROM users WHERE id = ?');
$get->bind_param('i', $userId);
$get->execute();
$user = $get->get_result()->fetch_assoc();
$get->close();

json_response([
    'success' => true,
    'message' => 'User berhasil disinkronkan ke MySQLi.',
    'data'    => $user,
]);
