<?php
/**
 * GET /api/tickets.php
 * Mengambil daftar tiket wisata, event, dan merchandise dari MySQLi.
 * Query params opsional: ?category=wisata|event|merchandise & ?search=...
 */
require_once __DIR__ . '/../config/db.php';

init_api();

$category = trim((string)($_GET['category'] ?? ''));
$search   = trim((string)($_GET['search'] ?? ''));

$sql = 'SELECT id, code, title, category, location_name, latitude, longitude, price, weight_gram, stock, image_asset, description, is_featured, created_at FROM tickets WHERE 1=1';
$params = [];
$types  = '';

if ($category !== '' && in_array($category, ['wisata', 'event', 'merchandise'], true)) {
    $sql .= ' AND category = ?';
    $params[] = $category;
    $types .= 's';
}

if ($search !== '') {
    $sql .= ' AND (title LIKE ? OR location_name LIKE ? OR description LIKE ?)';
    $like = '%' . $search . '%';
    $params[] = $like;
    $params[] = $like;
    $params[] = $like;
    $types .= 'sss';
}

$sql .= ' ORDER BY is_featured DESC, id ASC';

$stmt = $conn->prepare($sql);
if ($types !== '') {
    $stmt->bind_param($types, ...$params);
}
$stmt->execute();
$result = $stmt->get_result();

$tickets = [];
while ($row = $result->fetch_assoc()) {
    $row['id']          = (int)$row['id'];
    $row['latitude']    = (float)$row['latitude'];
    $row['longitude']   = (float)$row['longitude'];
    $row['price']       = (int)$row['price'];
    $row['weight_gram'] = (int)$row['weight_gram'];
    $row['stock']       = (int)$row['stock'];
    $row['is_featured'] = (bool)$row['is_featured'];
    $tickets[] = $row;
}
$stmt->close();

json_response([
    'success' => true,
    'count'   => count($tickets),
    'data'    => $tickets,
]);
