import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';
import '../models/order_model.dart';
import '../models/ticket_model.dart';
import '../models/user_session.dart';

class ApiResponse<T> {
  final T data;
  final bool isFromServer;
  final String? note;

  const ApiResponse({
    required this.data,
    required this.isFromServer,
    this.note,
  });
}

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const Duration _timeout = Duration(seconds: 8);

  /// Sinkronisasi akun Firebase (Email/Google + FCM Token) ke MySQLi.
  Future<UserSession> syncUser(UserSession session) async {
    try {
      final uri = Uri.parse('${AppConfig.apiBaseUrl}/api/auth_sync.php');
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'firebase_uid': session.firebaseUid,
              'name': session.name,
              'email': session.email,
              'auth_provider': session.authProvider,
              'fcm_token': session.fcmToken,
            }),
          )
          .timeout(_timeout);

      if (res.statusCode == 200) {
        final json = jsonDecode(res.body) as Map<String, dynamic>;
        final data = json['data'] as Map<String, dynamic>?;
        if (data != null && data['id'] != null) {
          return session.copyWith(
            dbUserId: int.tryParse(data['id'].toString()),
          );
        }
      }
    } catch (_) {
      // Tetap lanjutkan sesi lokal jika server PHP belum menyala
    }
    return session;
  }

  /// Ambil katalog tiket/wisata/merchandise dari MySQLi.
  Future<ApiResponse<List<TicketItem>>> fetchTickets({
    String category = '',
    String search = '',
  }) async {
    try {
      final params = <String, String>{};
      if (category.isNotEmpty) params['category'] = category;
      if (search.isNotEmpty) params['search'] = search;

      final uri = Uri.parse('${AppConfig.apiBaseUrl}/api/tickets.php')
          .replace(queryParameters: params.isEmpty ? null : params);

      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final list = (body['data'] as List<dynamic>? ?? [])
            .map((e) => TicketItem.fromJson(e as Map<String, dynamic>))
            .toList();
        return ApiResponse(data: list, isFromServer: true);
      }
    } catch (_) {}

    // Fallback katalog lokal jika backend PHP belum aktif
    var items = TicketItem.fallbackCatalog;
    if (category.isNotEmpty) {
      items = items.where((t) => t.category == category).toList();
    }
    if (search.isNotEmpty) {
      final q = search.toLowerCase();
      items = items
          .where((t) =>
              t.title.toLowerCase().contains(q) ||
              t.locationName.toLowerCase().contains(q))
          .toList();
    }
    return ApiResponse(
      data: items,
      isFromServer: false,
      note: 'Server PHP lokal belum terjangkau — menampilkan katalog offline.',
    );
  }

  /// Hitung ongkir ekspedisi (RajaOngkir API via PHP + fallback simulasi).
  Future<ApiResponse<List<ShippingOption>>> fetchShippingOptions({
    required String destinationCity,
    required int weightGram,
    String courier = 'jne',
  }) async {
    try {
      final uri = Uri.parse('${AppConfig.apiBaseUrl}/api/shipping_cost.php');
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'destination_city': destinationCity,
              'weight_gram': weightGram,
              'courier': courier,
            }),
          )
          .timeout(_timeout);

      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final list = (body['services'] as List<dynamic>? ?? [])
            .map((e) => ShippingOption.fromJson(e as Map<String, dynamic>))
            .toList();
        return ApiResponse(
          data: list,
          isFromServer: true,
          note: body['mode'] == 'live_rajaongkir'
              ? 'Tarif Live RajaOngkir'
              : 'Tarif Simulasi Ekspedisi (PHP)',
        );
      }
    } catch (_) {}

    // Fallback lokal
    final kg = (weightGram / 1000).ceil().clamp(1, 50);
    return ApiResponse(
      data: [
        const ShippingOption(
          courierCode: 'ETICKET',
          service: 'E-Ticket Instant',
          description: 'Dikirim instan ke email & aplikasi',
          cost: 0,
          etd: 'Instan',
        ),
        ShippingOption(
          courierCode: 'JNE',
          service: 'REG',
          description: 'Layanan Reguler (Tiket Fisik / Merch)',
          cost: 18000 * kg,
          etd: '2-3 Hari',
        ),
        ShippingOption(
          courierCode: 'JNT',
          service: 'EZ',
          description: 'J&T Express Reguler',
          cost: 19000 * kg,
          etd: '2-3 Hari',
        ),
        ShippingOption(
          courierCode: 'SICEPAT',
          service: 'BEST',
          description: 'Besok Sampai Tujuan',
          cost: 28000 * kg,
          etd: '1-2 Hari',
        ),
      ],
      isFromServer: false,
      note: 'Mode Offline — estimasi ongkir lokal.',
    );
  }

  /// Buat pesanan baru di MySQLi & dapatkan link pembayaran otomatis Midtrans.
  Future<ApiResponse<OrderItem>> createOrder({
    required UserSession user,
    required TicketItem ticket,
    required int qty,
    required ShippingOption shipping,
    required String destinationCity,
    required String shippingAddress,
  }) async {
    final subtotal = ticket.price * qty;
    final total = subtotal + shipping.cost;

    try {
      final uri = Uri.parse('${AppConfig.apiBaseUrl}/api/create_order.php');
      final res = await http
          .post(
            uri,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'user_id': user.dbUserId ?? 0,
              'firebase_uid': user.firebaseUid,
              'customer_name': user.name,
              'customer_email': user.email,
              'ticket_id': ticket.id,
              'qty': qty,
              'courier_code': shipping.courierCode,
              'courier_service': '${shipping.service} (${shipping.etd})',
              'destination_city': destinationCity,
              'shipping_address': shippingAddress,
              'shipping_cost': shipping.cost,
            }),
          )
          .timeout(_timeout);

      if (res.statusCode == 200 || res.statusCode == 201) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final data = body['data'] as Map<String, dynamic>;
        return ApiResponse(
          data: OrderItem.fromJson({
            ...data,
            'courier_code': shipping.courierCode,
            'courier_service': '${shipping.service} (${shipping.etd})',
            'destination_city': destinationCity,
            'created_at': DateTime.now().toIso8601String(),
          }),
          isFromServer: true,
          note: body['payment_mode'] == 'midtrans_sandbox'
              ? 'Midtrans Sandbox Live'
              : 'Midtrans Simulator PHP',
        );
      }
    } catch (_) {}

    // Fallback offline jika server PHP belum aktif
    final code = 'CKR-OFFLINE-${DateTime.now().millisecondsSinceEpoch % 100000}';
    return ApiResponse(
      data: OrderItem(
        id: 0,
        orderCode: code,
        ticketTitle: ticket.title,
        qty: qty,
        subtotal: subtotal,
        courierCode: shipping.courierCode,
        courierService: '${shipping.service} (${shipping.etd})',
        destinationCity: destinationCity,
        shippingCost: shipping.cost,
        totalAmount: total,
        paymentStatus: 'pending',
        paymentUrl: null,
        trackingNumber: '${shipping.courierCode}99887766',
        createdAt: DateTime.now().toIso8601String(),
      ),
      isFromServer: false,
      note: 'Server PHP lokal belum aktif — order dibuat dalam mode offline.',
    );
  }

  /// Ambil riwayat pesanan dari MySQLi.
  Future<ApiResponse<List<OrderItem>>> fetchOrders(UserSession user) async {
    try {
      final params = <String, String>{};
      if (user.dbUserId != null && user.dbUserId! > 0) {
        params['user_id'] = user.dbUserId.toString();
      } else if (user.firebaseUid.isNotEmpty) {
        params['firebase_uid'] = user.firebaseUid;
      }

      final uri = Uri.parse('${AppConfig.apiBaseUrl}/api/orders.php')
          .replace(queryParameters: params.isEmpty ? null : params);

      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        final list = (body['data'] as List<dynamic>? ?? [])
            .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
            .toList();
        return ApiResponse(data: list, isFromServer: true);
      }
    } catch (_) {}

    return const ApiResponse(
      data: [],
      isFromServer: false,
      note: 'Belum terhubung ke server PHP MySQLi.',
    );
  }
}
