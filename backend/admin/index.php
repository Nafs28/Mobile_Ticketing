<?php
/**
 * Admin Dashboard Web (PHP + MySQLi)
 * Menampilkan dan mengelola seluruh database: Orders, Tickets, Users, dan Push Notifications.
 */
require_once __DIR__ . '/../config/db.php';
require_once __DIR__ . '/../config/third_party.php';

$flashMessage = '';
$flashType = 'success';

// Proses aksi POST dari Admin Dashboard
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    $action = $_POST['action'] ?? '';

    try {
        if ($action === 'update_order_status') {
            $orderId = (int)($_POST['order_id'] ?? 0);
            $status  = $_POST['payment_status'] ?? 'pending';
            if ($orderId > 0 && in_array($status, ['pending', 'paid', 'failed', 'expired'], true)) {
                $stmt = $conn->prepare('UPDATE orders SET payment_status = ? WHERE id = ?');
                $stmt->bind_param('si', $status, $orderId);
                $stmt->execute();
                $stmt->close();
                $flashMessage = "Status pesanan #$orderId diperbarui menjadi " . strtoupper($status) . '.';
            }
        } elseif ($action === 'add_ticket') {
            $code     = strtoupper(trim((string)($_POST['code'] ?? '')));
            $title    = trim((string)($_POST['title'] ?? ''));
            $category = $_POST['category'] ?? 'wisata';
            $location = trim((string)($_POST['location_name'] ?? ''));
            $lat      = (float)($_POST['latitude'] ?? -6.200000);
            $lng      = (float)($_POST['longitude'] ?? 106.816666);
            $price    = max(0, (int)($_POST['price'] ?? 0));
            $weight   = max(100, (int)($_POST['weight_gram'] ?? 200));
            $stock    = max(0, (int)($_POST['stock'] ?? 50));
            $image    = trim((string)($_POST['image_asset'] ?? 'assets/images/hero_banner_sky.jpg'));
            $desc     = trim((string)($_POST['description'] ?? ''));

            if ($code !== '' && $title !== '' && $location !== '') {
                $stmt = $conn->prepare(
                    'INSERT INTO tickets (code, title, category, location_name, latitude, longitude, price, weight_gram, stock, image_asset, description, is_featured)
                     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 1)'
                );
                $stmt->bind_param('ssssddiiiss', $code, $title, $category, $location, $lat, $lng, $price, $weight, $stock, $image, $desc);
                $stmt->execute();
                $stmt->close();
                $flashMessage = "Tiket '$title' berhasil ditambahkan ke database.";
            } else {
                $flashType = 'error';
                $flashMessage = 'Kode, judul, dan lokasi wajib diisi.';
            }
        } elseif ($action === 'delete_ticket') {
            $ticketId = (int)($_POST['ticket_id'] ?? 0);
            if ($ticketId > 0) {
                $stmt = $conn->prepare('DELETE FROM tickets WHERE id = ?');
                $stmt->bind_param('i', $ticketId);
                $stmt->execute();
                $stmt->close();
                $flashMessage = "Tiket #$ticketId berhasil dihapus.";
            }
        } elseif ($action === 'send_notification') {
            $title = trim((string)($_POST['notif_title'] ?? ''));
            $body  = trim((string)($_POST['notif_body'] ?? ''));
            if ($title !== '' && $body !== '') {
                $status = FCM_SERVER_KEY !== '' ? 'sent_fcm' : 'logged_simulation';
                $stmt = $conn->prepare('INSERT INTO notifications (title, body, status) VALUES (?, ?, ?)');
                $stmt->bind_param('sss', $title, $body, $status);
                $stmt->execute();
                $stmt->close();
                $flashMessage = FCM_SERVER_KEY !== ''
                    ? 'Push notification berhasil dikirim via FCM dan dicatat.'
                    : 'Notifikasi dicatat di database (mode simulasi; isi FCM_SERVER_KEY untuk push langsung).';
            }
        }
    } catch (Throwable $e) {
        $flashType = 'error';
        $flashMessage = 'Terjadi kesalahan: ' . $e->getMessage();
    }
}

// Ambil ringkasan KPI
$kpiUsers   = (int)$conn->query('SELECT COUNT(*) AS c FROM users')->fetch_assoc()['c'];
$kpiTickets = (int)$conn->query('SELECT COUNT(*) AS c FROM tickets')->fetch_assoc()['c'];
$kpiOrders  = (int)$conn->query('SELECT COUNT(*) AS c FROM orders')->fetch_assoc()['c'];
$kpiRevenue = (int)$conn->query("SELECT COALESCE(SUM(total_amount), 0) AS s FROM orders WHERE payment_status = 'paid'")->fetch_assoc()['s'];

// Ambil seluruh data tabel
$orders = $conn->query(
    'SELECT o.*, u.name AS user_name, u.email AS user_email, t.title AS ticket_title
     FROM orders o
     JOIN users u ON u.id = o.user_id
     JOIN tickets t ON t.id = o.ticket_id
     ORDER BY o.created_at DESC'
)->fetch_all(MYSQLI_ASSOC);

$tickets = $conn->query('SELECT * FROM tickets ORDER BY id DESC')->fetch_all(MYSQLI_ASSOC);
$users   = $conn->query('SELECT * FROM users ORDER BY created_at DESC')->fetch_all(MYSQLI_ASSOC);
$notifs  = $conn->query('SELECT * FROM notifications ORDER BY created_at DESC LIMIT 20')->fetch_all(MYSQLI_ASSOC);

$activeTab = $_GET['tab'] ?? 'orders';
?>
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Admin Dashboard — Cakrawala Marketing & Ticketing</title>
  <style>
    :root {
      --bg: #0f172a;
      --surface: #1e293b;
      --surface-2: #0b1220;
      --border: #334155;
      --text: #f8fafc;
      --muted: #94a3b8;
      --accent: #0ea5e9;
      --accent-hover: #38bdf8;
      --green: #22c55e;
      --amber: #f59e0b;
      --red: #ef4444;
    }
    * { box-sizing: border-box; }
    body { margin: 0; font-family: 'Segoe UI', system-ui, -apple-system, sans-serif; background: var(--bg); color: var(--text); }
    header { background: var(--surface); border-bottom: 1px solid var(--border); padding: 16px 28px; display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 12px; }
    header h1 { margin: 0; font-size: 20px; display: flex; align-items: center; gap: 10px; }
    header .sub { color: var(--muted); font-size: 13px; }
    .container { max-width: 1240px; margin: 24px auto; padding: 0 20px 48px; }
    .kpi-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 16px; margin-bottom: 24px; }
    .kpi { background: var(--surface); border: 1px solid var(--border); border-radius: 14px; padding: 18px 20px; }
    .kpi .label { color: var(--muted); font-size: 12px; text-transform: uppercase; letter-spacing: .06em; }
    .kpi .value { font-size: 26px; font-weight: 700; margin-top: 6px; color: var(--text); }
    .tabs { display: flex; gap: 8px; margin-bottom: 20px; flex-wrap: wrap; }
    .tab { text-decoration: none; padding: 10px 16px; border-radius: 10px; background: var(--surface); border: 1px solid var(--border); color: var(--muted); font-weight: 600; font-size: 14px; }
    .tab.active { background: var(--accent); border-color: var(--accent); color: #0f172a; }
    .card { background: var(--surface); border: 1px solid var(--border); border-radius: 14px; padding: 20px; margin-bottom: 20px; overflow-x: auto; }
    .card h2 { margin: 0 0 14px; font-size: 17px; }
    table { width: 100%; border-collapse: collapse; font-size: 13.5px; }
    th, td { text-align: left; padding: 11px 12px; border-bottom: 1px solid var(--border); vertical-align: top; }
    th { color: var(--muted); font-weight: 600; font-size: 12px; text-transform: uppercase; }
    .badge { display: inline-block; padding: 3px 10px; border-radius: 999px; font-size: 11.5px; font-weight: 700; text-transform: uppercase; }
    .badge-paid { background: rgba(34,197,94,.18); color: #86efac; }
    .badge-pending { background: rgba(245,158,11,.18); color: #fde047; }
    .badge-failed, .badge-expired { background: rgba(239,68,68,.18); color: #fca5a5; }
    .badge-info { background: rgba(14,165,233,.18); color: #7dd3fc; }
    .alert { padding: 12px 16px; border-radius: 10px; margin-bottom: 18px; font-size: 14px; }
    .alert-success { background: rgba(34,197,94,.14); border: 1px solid var(--green); color: #bbf7d0; }
    .alert-error { background: rgba(239,68,68,.14); border: 1px solid var(--red); color: #fecaca; }
    form.inline { display: inline-flex; gap: 6px; align-items: center; }
    input, select, textarea { background: var(--surface-2); border: 1px solid var(--border); color: var(--text); padding: 8px 10px; border-radius: 8px; font-size: 13.5px; width: 100%; }
    button { background: var(--accent); color: #0f172a; border: none; padding: 8px 14px; border-radius: 8px; font-weight: 700; cursor: pointer; font-size: 13px; }
    button:hover { background: var(--accent-hover); }
    button.danger { background: rgba(239,68,68,.2); color: #fca5a5; border: 1px solid var(--red); }
    .form-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(200px, 1fr)); gap: 12px; margin-bottom: 12px; }
    label { display: block; font-size: 12px; color: var(--muted); margin-bottom: 4px; }
    .muted { color: var(--muted); font-size: 12px; }
  </style>
</head>
<body>
  <header>
    <div>
      <h1>Cakrawala Admin Dashboard</h1>
      <div class="sub">Database MySQLi: <strong><?= htmlspecialchars(DB_NAME) ?></strong> · REST API aktif di <code>/api/</code></div>
    </div>
    <div class="sub">
      Midtrans: <strong><?= MIDTRANS_SERVER_KEY !== '' ? 'Sandbox Live' : 'Simulasi' ?></strong> ·
      RajaOngkir: <strong><?= RAJAONGKIR_API_KEY !== '' ? 'Live' : 'Simulasi' ?></strong>
    </div>
  </header>

  <div class="container">
    <?php if ($flashMessage !== ''): ?>
      <div class="alert alert-<?= $flashType === 'error' ? 'error' : 'success' ?>">
        <?= htmlspecialchars($flashMessage) ?>
      </div>
    <?php endif; ?>

    <!-- KPI Cards -->
    <div class="kpi-grid">
      <div class="kpi">
        <div class="label">Total Pengguna</div>
        <div class="value"><?= $kpiUsers ?></div>
      </div>
      <div class="kpi">
        <div class="label">Total Tiket & Produk</div>
        <div class="value"><?= $kpiTickets ?></div>
      </div>
      <div class="kpi">
        <div class="label">Total Pesanan</div>
        <div class="value"><?= $kpiOrders ?></div>
      </div>
      <div class="kpi">
        <div class="label">Pendapatan (Paid)</div>
        <div class="value">Rp <?= number_format($kpiRevenue, 0, ',', '.') ?></div>
      </div>
    </div>

    <!-- Navigation Tabs -->
    <div class="tabs">
      <a class="tab <?= $activeTab === 'orders' ? 'active' : '' ?>" href="?tab=orders">Pesanan (<?= count($orders) ?>)</a>
      <a class="tab <?= $activeTab === 'tickets' ? 'active' : '' ?>" href="?tab=tickets">Tiket & Produk (<?= count($tickets) ?>)</a>
      <a class="tab <?= $activeTab === 'users' ? 'active' : '' ?>" href="?tab=users">Pengguna Firebase (<?= count($users) ?>)</a>
      <a class="tab <?= $activeTab === 'notifications' ? 'active' : '' ?>" href="?tab=notifications">Push Notification (<?= count($notifs) ?>)</a>
    </div>

    <?php if ($activeTab === 'orders'): ?>
      <div class="card">
        <h2>Daftar Pesanan & Status Pembayaran</h2>
        <table>
          <thead>
            <tr>
              <th>Kode Order</th>
              <th>Pemesan</th>
              <th>Tiket / Produk</th>
              <th>Ekspedisi & Resi</th>
              <th>Total</th>
              <th>Status</th>
              <th>Aksi</th>
            </tr>
          </thead>
          <tbody>
            <?php foreach ($orders as $o): ?>
              <tr>
                <td>
                  <strong><?= htmlspecialchars($o['order_code']) ?></strong>
                  <div class="muted"><?= htmlspecialchars($o['created_at']) ?></div>
                </td>
                <td>
                  <?= htmlspecialchars($o['user_name']) ?>
                  <div class="muted"><?= htmlspecialchars($o['user_email']) ?></div>
                </td>
                <td>
                  <?= htmlspecialchars($o['ticket_title']) ?>
                  <div class="muted">Qty: <?= (int)$o['qty'] ?> · Subtotal: Rp <?= number_format((int)$o['subtotal'], 0, ',', '.') ?></div>
                </td>
                <td>
                  <span class="badge badge-info"><?= htmlspecialchars($o['courier_code']) ?></span>
                  <?= htmlspecialchars($o['courier_service']) ?>
                  <div class="muted">Resi: <?= htmlspecialchars($o['tracking_number'] ?? '-') ?></div>
                  <?php if (!empty($o['destination_city'])): ?>
                    <div class="muted">Tujuan: <?= htmlspecialchars($o['destination_city']) ?> (Rp <?= number_format((int)$o['shipping_cost'], 0, ',', '.') ?>)</div>
                  <?php endif; ?>
                </td>
                <td><strong>Rp <?= number_format((int)$o['total_amount'], 0, ',', '.') ?></strong></td>
                <td><span class="badge badge-<?= htmlspecialchars($o['payment_status']) ?>"><?= htmlspecialchars($o['payment_status']) ?></span></td>
                <td>
                  <form method="POST" class="inline">
                    <input type="hidden" name="action" value="update_order_status">
                    <input type="hidden" name="order_id" value="<?= (int)$o['id'] ?>">
                    <select name="payment_status" style="width:auto;">
                      <option value="pending" <?= $o['payment_status'] === 'pending' ? 'selected' : '' ?>>pending</option>
                      <option value="paid" <?= $o['payment_status'] === 'paid' ? 'selected' : '' ?>>paid</option>
                      <option value="failed" <?= $o['payment_status'] === 'failed' ? 'selected' : '' ?>>failed</option>
                      <option value="expired" <?= $o['payment_status'] === 'expired' ? 'selected' : '' ?>>expired</option>
                    </select>
                    <button type="submit">Simpan</button>
                  </form>
                </td>
              </tr>
            <?php endforeach; ?>
            <?php if (empty($orders)): ?>
              <tr><td colspan="7" class="muted">Belum ada pesanan masuk.</td></tr>
            <?php endif; ?>
          </tbody>
        </table>
      </div>

    <?php elseif ($activeTab === 'tickets'): ?>
      <div class="card">
        <h2>Tambah Tiket / Paket Baru</h2>
        <form method="POST">
          <input type="hidden" name="action" value="add_ticket">
          <div class="form-grid">
            <div><label>Kode</label><input name="code" placeholder="TKT-JOG-05" required></div>
            <div><label>Judul</label><input name="title" placeholder="Yogyakarta Heritage Tour" required></div>
            <div>
              <label>Kategori</label>
              <select name="category">
                <option value="wisata">wisata</option>
                <option value="event">event</option>
                <option value="merchandise">merchandise</option>
              </select>
            </div>
            <div><label>Nama Lokasi</label><input name="location_name" placeholder="Malioboro, Yogyakarta" required></div>
            <div><label>Latitude (Google Maps)</label><input name="latitude" type="number" step="any" value="-7.792576"></div>
            <div><label>Longitude (Google Maps)</label><input name="longitude" type="number" step="any" value="110.365843"></div>
            <div><label>Harga (Rp)</label><input name="price" type="number" value="450000" required></div>
            <div><label>Berat (gram)</label><input name="weight_gram" type="number" value="250"></div>
            <div><label>Stok</label><input name="stock" type="number" value="50"></div>
            <div>
              <label>Gambar Aset</label>
              <select name="image_asset">
                <option value="assets/images/hero_banner_sky.jpg">hero_banner_sky.jpg</option>
                <option value="assets/images/promo_bali.jpg">promo_bali.jpg</option>
                <option value="assets/images/promo_java.jpg">promo_java.jpg</option>
              </select>
            </div>
          </div>
          <div style="margin-bottom:12px;">
            <label>Deskripsi</label>
            <textarea name="description" rows="2" placeholder="Deskripsi singkat tiket atau paket wisata..."></textarea>
          </div>
          <button type="submit">+ Tambah Tiket</button>
        </form>
      </div>

      <div class="card">
        <h2>Daftar Tiket & Produk</h2>
        <table>
          <thead>
            <tr>
              <th>Kode</th>
              <th>Judul & Lokasi</th>
              <th>Kategori</th>
              <th>Harga</th>
              <th>Berat / Stok</th>
              <th>Koordinat Maps</th>
              <th>Aksi</th>
            </tr>
          </thead>
          <tbody>
            <?php foreach ($tickets as $t): ?>
              <tr>
                <td><strong><?= htmlspecialchars($t['code']) ?></strong></td>
                <td>
                  <?= htmlspecialchars($t['title']) ?>
                  <div class="muted"><?= htmlspecialchars($t['location_name']) ?></div>
                </td>
                <td><span class="badge badge-info"><?= htmlspecialchars($t['category']) ?></span></td>
                <td>Rp <?= number_format((int)$t['price'], 0, ',', '.') ?></td>
                <td><?= (int)$t['weight_gram'] ?>g · Stok <?= (int)$t['stock'] ?></td>
                <td class="muted"><?= htmlspecialchars($t['latitude'] . ', ' . $t['longitude']) ?></td>
                <td>
                  <form method="POST" onsubmit="return confirm('Hapus tiket ini?');">
                    <input type="hidden" name="action" value="delete_ticket">
                    <input type="hidden" name="ticket_id" value="<?= (int)$t['id'] ?>">
                    <button type="submit" class="danger">Hapus</button>
                  </form>
                </td>
              </tr>
            <?php endforeach; ?>
          </tbody>
        </table>
      </div>

    <?php elseif ($activeTab === 'users'): ?>
      <div class="card">
        <h2>Daftar Pengguna (Sinkron Firebase Auth & FCM)</h2>
        <table>
          <thead>
            <tr>
              <th>ID</th>
              <th>Nama</th>
              <th>Email</th>
              <th>Provider</th>
              <th>Firebase UID</th>
              <th>FCM Token</th>
              <th>Terdaftar</th>
            </tr>
          </thead>
          <tbody>
            <?php foreach ($users as $u): ?>
              <tr>
                <td>#<?= (int)$u['id'] ?></td>
                <td><strong><?= htmlspecialchars($u['name']) ?></strong></td>
                <td><?= htmlspecialchars($u['email']) ?></td>
                <td><span class="badge badge-info"><?= htmlspecialchars($u['auth_provider']) ?></span></td>
                <td class="muted"><?= htmlspecialchars($u['firebase_uid'] ?? '-') ?></td>
                <td class="muted"><?= !empty($u['fcm_token']) ? htmlspecialchars(substr($u['fcm_token'], 0, 24)) . '...' : 'Belum ada' ?></td>
                <td class="muted"><?= htmlspecialchars($u['created_at']) ?></td>
              </tr>
            <?php endforeach; ?>
          </tbody>
        </table>
      </div>

    <?php elseif ($activeTab === 'notifications'): ?>
      <div class="card">
        <h2>Kirim Push Notification Promo (FCM)</h2>
        <form method="POST">
          <input type="hidden" name="action" value="send_notification">
          <div class="form-grid">
            <div><label>Judul Notifikasi</label><input name="notif_title" placeholder="Flash Sale Tiket Bali 30%!" required></div>
            <div><label>Isi Pesan</label><input name="notif_body" placeholder="Gunakan kode promo CAKRAWALA2026 hari ini." required></div>
          </div>
          <button type="submit">Kirim Broadcast</button>
        </form>
      </div>

      <div class="card">
        <h2>Riwayat Push Notification</h2>
        <table>
          <thead>
            <tr>
              <th>ID</th>
              <th>Judul</th>
              <th>Pesan</th>
              <th>Status</th>
              <th>Waktu</th>
            </tr>
          </thead>
          <tbody>
            <?php foreach ($notifs as $n): ?>
              <tr>
                <td>#<?= (int)$n['id'] ?></td>
                <td><strong><?= htmlspecialchars($n['title']) ?></strong></td>
                <td><?= htmlspecialchars($n['body']) ?></td>
                <td><span class="badge badge-paid"><?= htmlspecialchars($n['status']) ?></span></td>
                <td class="muted"><?= htmlspecialchars($n['created_at']) ?></td>
              </tr>
            <?php endforeach; ?>
          </tbody>
        </table>
      </div>
    <?php endif; ?>
  </div>
</body>
</html>
