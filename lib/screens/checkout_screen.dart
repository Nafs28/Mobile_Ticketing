import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/order_model.dart';
import '../models/ticket_model.dart';
import '../models/user_session.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';

class CheckoutScreen extends StatefulWidget {
  final TicketItem ticket;
  final int qty;
  final UserSession user;

  const CheckoutScreen({
    super.key,
    required this.ticket,
    required this.qty,
    required this.user,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _addressCtrl = TextEditingController(
    text: 'Jl. Sudirman No. 45, Jakarta Selatan',
  );
  String _selectedCity = 'Jakarta Selatan';
  final List<String> _cities = const [
    'Jakarta Selatan',
    'Bandung',
    'Surabaya',
    'Yogyakarta',
    'Denpasar (Bali)',
    'Medan',
    'Makassar',
  ];

  bool _loadingShipping = true;
  bool _submitting = false;
  String? _shippingNote;
  List<ShippingOption> _shippingOptions = [];
  ShippingOption? _selectedShipping;

  @override
  void initState() {
    super.initState();
    _loadShippingOptions();
  }

  @override
  void dispose() {
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadShippingOptions() async {
    setState(() => _loadingShipping = true);
    final res = await ApiService.instance.fetchShippingOptions(
      destinationCity: _selectedCity,
      weightGram: widget.ticket.weightGram * widget.qty,
    );
    if (!mounted) return;
    setState(() {
      _shippingOptions = res.data;
      _selectedShipping = res.data.isNotEmpty ? res.data.first : null;
      _shippingNote = res.note;
      _loadingShipping = false;
    });
  }

  Future<void> _processOrder() async {
    if (_selectedShipping == null) return;
    setState(() => _submitting = true);

    final res = await ApiService.instance.createOrder(
      user: widget.user,
      ticket: widget.ticket,
      qty: widget.qty,
      shipping: _selectedShipping!,
      destinationCity: _selectedCity,
      shippingAddress: _addressCtrl.text.trim(),
    );

    if (!mounted) return;
    setState(() => _submitting = false);

    final order = res.data;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Pesanan Dibuat!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kode Order: ${order.orderCode}'),
            Text('Total Bayar: ${formatRupiah(order.totalAmount)}'),
            Text('Resi / E-Ticket: ${order.trackingNumber ?? "-"}'),
            if (res.note != null) ...[
              const SizedBox(height: 8),
              Text(
                'Gateway: ${res.note}',
                style: const TextStyle(fontSize: 12, color: Colors.blueGrey),
              ),
            ],
            const SizedBox(height: 12),
            const Text(
              'Klik "Bayar Sekarang" untuk membuka halaman pembayaran otomatis Midtrans.',
              style: TextStyle(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context, true);
            },
            child: const Text('Nanti Saja'),
          ),
          if (order.paymentUrl != null)
            FilledButton.icon(
              onPressed: () async {
                final uri = Uri.parse(order.paymentUrl!);
                await launchUrl(uri, mode: LaunchMode.externalApplication);
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) Navigator.pop(context, true);
              },
              icon: const Icon(Icons.payment_rounded),
              label: const Text('Bayar Sekarang'),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = widget.ticket.price * widget.qty;
    final shippingCost = _selectedShipping?.cost ?? 0;
    final grandTotal = subtotal + shippingCost;

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout & Ekspedisi')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  widget.ticket.imageAsset,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                ),
              ),
              title: Text(
                widget.ticket.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${widget.qty}x · ${formatRupiah(widget.ticket.price)} · Total berat ${widget.ticket.weightGram * widget.qty}g',
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Tujuan & Pengiriman Ekspedisi',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _selectedCity,
            decoration: const InputDecoration(
              labelText: 'Kota Tujuan (Cek Ongkir)',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.location_city_rounded),
            ),
            items: _cities
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (val) {
              if (val != null) {
                setState(() => _selectedCity = val);
                _loadShippingOptions();
              }
            },
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _addressCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Alamat Lengkap Pengiriman',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.home_outlined),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pilih Layanan Ekspedisi',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
              if (_shippingNote != null)
                Text(
                  _shippingNote!,
                  style: const TextStyle(fontSize: 11.5, color: Colors.blue),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_loadingShipping)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: CircularProgressIndicator(),
              ),
            )
          else
            RadioGroup<ShippingOption>(
              groupValue: _selectedShipping,
              onChanged: (v) => setState(() => _selectedShipping = v),
              child: Column(
                children: _shippingOptions.map((opt) {
                  return Card(
                    child: RadioListTile<ShippingOption>(
                      value: opt,
                      title: Text(
                        '${opt.courierCode} ${opt.service} (${opt.etd})',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(opt.description),
                      secondary: Text(
                        opt.cost == 0 ? 'GRATIS' : formatRupiah(opt.cost),
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _SummaryRow('Subtotal Tiket', formatRupiah(subtotal)),
                  const SizedBox(height: 6),
                  _SummaryRow('Ongkos Kirim', formatRupiah(shippingCost)),
                  const Divider(height: 20),
                  _SummaryRow(
                    'Total Pembayaran',
                    formatRupiah(grandTotal),
                    isBold: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _submitting ? null : _processOrder,
            icon: _submitting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.payments_rounded),
            label: Text(
              _submitting
                  ? 'Memproses ke Midtrans...'
                  : 'Bayar Otomatis (Midtrans)',
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;

  const _SummaryRow(this.label, this.value, {this.isBold = false});

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
      fontSize: isBold ? 16 : 14,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}
