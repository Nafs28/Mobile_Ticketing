class ShippingOption {
  final String courierCode;
  final String service;
  final String description;
  final int cost;
  final String etd;

  const ShippingOption({
    required this.courierCode,
    required this.service,
    required this.description,
    required this.cost,
    required this.etd,
  });

  factory ShippingOption.fromJson(Map<String, dynamic> json) {
    return ShippingOption(
      courierCode: (json['courier_code'] ?? 'ETICKET').toString(),
      service: (json['service'] ?? 'REG').toString(),
      description: (json['description'] ?? '').toString(),
      cost: int.tryParse(json['cost'].toString()) ?? 0,
      etd: (json['etd'] ?? '-').toString(),
    );
  }
}

class OrderItem {
  final int id;
  final String orderCode;
  final String ticketTitle;
  final int qty;
  final int subtotal;
  final String courierCode;
  final String courierService;
  final String destinationCity;
  final int shippingCost;
  final int totalAmount;
  final String paymentStatus;
  final String? paymentUrl;
  final String? trackingNumber;
  final String createdAt;

  const OrderItem({
    required this.id,
    required this.orderCode,
    required this.ticketTitle,
    required this.qty,
    required this.subtotal,
    required this.courierCode,
    required this.courierService,
    required this.destinationCity,
    required this.shippingCost,
    required this.totalAmount,
    required this.paymentStatus,
    this.paymentUrl,
    this.trackingNumber,
    required this.createdAt,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: int.tryParse(json['id'].toString()) ?? 0,
      orderCode: (json['order_code'] ?? '').toString(),
      ticketTitle: (json['ticket_title'] ?? 'Tiket Cakrawala').toString(),
      qty: int.tryParse(json['qty'].toString()) ?? 1,
      subtotal: int.tryParse(json['subtotal'].toString()) ?? 0,
      courierCode: (json['courier_code'] ?? 'ETICKET').toString(),
      courierService: (json['courier_service'] ?? '').toString(),
      destinationCity: (json['destination_city'] ?? '').toString(),
      shippingCost: int.tryParse(json['shipping_cost'].toString()) ?? 0,
      totalAmount: int.tryParse(json['total_amount'].toString()) ?? 0,
      paymentStatus: (json['payment_status'] ?? 'pending').toString(),
      paymentUrl: json['payment_url']?.toString(),
      trackingNumber: json['tracking_number']?.toString(),
      createdAt: (json['created_at'] ?? '').toString(),
    );
  }
}
