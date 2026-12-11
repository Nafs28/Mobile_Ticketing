<?php
/**
 * Halaman Simulasi Pembayaran Otomatis (Fallback Midtrans Snap Sandbox)
 * Memungkinkan pengujian pembayaran 1-klik yang langsung mengupdate MySQLi menjadi PAID.
 */
require_once __DIR__ . '/../config/db.php';

$orderCode = trim((string)($_GET['order_code'] ?? $_POST['order_code'] ?? ''));
if ($orderCode === '') {
    die('Kode order tidak ditemukan.');
}

$message = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST' && isset($_POST['action'])) {
    $action = $_POST['action'];
    $newStatus = $action === 'pay' ? 'paid' : 'failed';
    $upd = $conn->prepare('UPDATE orders SET payment_status = ? WHERE order_code = ?');
    $upd->bind_param('ss', $newStatus, $orderCode);
    $upd->execute();
    $upd->close();
    $message = $newStatus === 'paid'
        ? 'Pembayaran berhasil dikonfirmasi otomatis! Status pesanan kini PAID.'
        : 'Pembayaran dibatalkan. Status pesanan kini FAILED.';
}

$stmt = $conn->prepare(
    'SELECT o.*, t.title AS ticket_title, u.name AS customer_name, u.email AS customer_email
     FROM orders o
     JOIN tickets t ON t.id = o.ticket_id
     JOIN users u ON u.id = o.user_id
     WHERE o.order_code = ? LIMIT 1'
);
$stmt->bind_param('s', $orderCode);
$stmt->execute();
$order = $stmt->get_result()->fetch_assoc();
$stmt->close();

if (!$order) {
    die('Pesanan tidak ditemukan di database.');
}
?>
<!DOCTYPE html>
<html lang="id">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Midtrans Sandbox Simulator - <?= htmlspecialchars($order['order_code']) ?></title>
  <style>
    body { font-family: 'Segoe UI', system-ui, sans-serif; background: #0f172a; color: #f8fafc; display: flex; align-items: center; justify-content: center; min-height: 100vh; margin: 0; padding: 16px; }
    .card { background: #1e293b; border: 1px solid #334155; border-radius: 16px; max-width: 460px; width: 100%; padding: 28px; box-shadow: 0 20px 40px rgba(0,0,0,0.4); }
    .badge { display: inline-block; padding: 4px 12px; border-radius: 999px; font-size: 12px; font-weight: 700; text-transform: uppercase; }
    .paid { background: #166534; color: #bbf7d0; }
    .pending { background: #854d0e; color: #fef08a; }
    .failed { background: #991b1b; color: #fecaca; }
    .row { display: flex; justify-content: space-between; margin: 10px 0; font-size: 14px; color: #cbd5e1; }
    .total { font-size: 20px; font-weight: 700; color: #38bdf8; border-top: 1px solid #334155; padding-top: 14px; margin-top: 14px; }
    button { width: 100%; padding: 14px; border: none; border-radius: 10px; font-size: 15px; font-weight: 700; cursor: pointer; margin-top: 12px; }
    .btn-pay { background: #0ea5e9; color: #0f172a; }
    .btn-pay:hover { background: #38bdf8; }
    .btn-fail { background: transparent; border: 1px solid #ef4444; color: #fca5a5; }
    .alert { background: #064e3b; border: 1px solid #10b981; color: #a7f3d0; padding: 12px; border-radius: 10px; margin-bottom: 16px; font-size: 14px; }
  </style>
</head>
<body>
  <div class="card">
    <div style="display:flex;justify-content:space-between;align-items:center;margin-bottom:16px;">
      <strong>Cakrawala Pay (Midtrans Sim)</strong>
      <span class="badge <?= htmlspecialchars($order['payment_status']) ?>"><?= htmlspecialchars($order['payment_status']) ?></span>
    </div>
    <?php if ($message !== ''): ?>
      <div class="alert"><?= htmlspecialchars($message) ?></div>
    <?php endif; ?>
    <div class="row"><span>Kode Order</span><strong><?= htmlspecialchars($order['order_code']) ?></strong></div>
    <div class="row"><span>Pemesan</span><span><?= htmlspecialchars($order['customer_name']) ?></span></div>
    <div class="row"><span>Produk</span><span><?= htmlspecialchars($order['ticket_title']) ?> (x<?= (int)$order['qty'] ?>)</span></div>
    <div class="row"><span>Ekspedisi</span><span><?= htmlspecialchars($order['courier_code'] . ' ' . $order['courier_service']) ?></span></div>
    <div class="row"><span>Ongkir</span><span>Rp <?= number_format((int)$order['shipping_cost'], 0, ',', '.') ?></span></div>
    <div class="row total"><span>Total Bayar</span><span>Rp <?= number_format((int)$order['total_amount'], 0, ',', '.') ?></span></div>

    <?php if ($order['payment_status'] === 'pending'): ?>
      <form method="POST">
        <input type="hidden" name="order_code" value="<?= htmlspecialchars($order['order_code']) ?>">
        <button class="btn-pay" type="submit" name="action" value="pay">Bayar Sekarang (QRIS / VA Otomatis)</button>
        <button class="btn-fail" type="submit" name="action" value="fail">Simulasikan Gagal</button>
      </form>
    <?php else: ?>
      <p style="text-align:center;color:#94a3b8;margin-top:18px;font-size:13px;">
        Anda dapat menutup halaman ini dan kembali ke aplikasi Cakrawala.
      </p>
    <?php endif; ?>
  </div>
</body>
</html>
