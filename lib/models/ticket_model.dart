class TicketItem {
  final int id;
  final String code;
  final String title;
  final String category;
  final String locationName;
  final double latitude;
  final double longitude;
  final int price;
  final int weightGram;
  final int stock;
  final String imageAsset;
  final String description;
  final bool isFeatured;

  const TicketItem({
    required this.id,
    required this.code,
    required this.title,
    required this.category,
    required this.locationName,
    required this.latitude,
    required this.longitude,
    required this.price,
    required this.weightGram,
    required this.stock,
    required this.imageAsset,
    required this.description,
    this.isFeatured = false,
  });

  factory TicketItem.fromJson(Map<String, dynamic> json) {
    return TicketItem(
      id: int.tryParse(json['id'].toString()) ?? 0,
      code: (json['code'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      category: (json['category'] ?? 'wisata').toString(),
      locationName: (json['location_name'] ?? '').toString(),
      latitude: double.tryParse(json['latitude'].toString()) ?? -6.200000,
      longitude: double.tryParse(json['longitude'].toString()) ?? 106.816666,
      price: int.tryParse(json['price'].toString()) ?? 0,
      weightGram: int.tryParse(json['weight_gram'].toString()) ?? 200,
      stock: int.tryParse(json['stock'].toString()) ?? 0,
      imageAsset: (json['image_asset'] ?? 'assets/images/hero_banner_sky.jpg').toString(),
      description: (json['description'] ?? '').toString(),
      isFeatured: json['is_featured'] == true || json['is_featured'] == 1,
    );
  }

  /// Katalog bawaan (fallback otomatis jika server PHP MySQLi lokal belum dijalankan).
  static const List<TicketItem> fallbackCatalog = [
    TicketItem(
      id: 1,
      code: 'TKT-SKY-01',
      title: 'Cakrawala Sky Festival 2026',
      category: 'event',
      locationName: 'Gelora Bung Karno, Jakarta',
      latitude: -6.2185701,
      longitude: 106.8024834,
      price: 350000,
      weightGram: 150,
      stock: 250,
      imageAsset: 'assets/images/hero_banner_sky.jpg',
      description:
          'Festival musik & pameran wisata terbesar tahun ini. Termasuk wristband fisik atau e-ticket dan akses seluruh panggung.',
      isFeatured: true,
    ),
    TicketItem(
      id: 2,
      code: 'TKT-BAL-02',
      title: 'Bali Nusa Penida & Ubud Escape 3H2M',
      category: 'wisata',
      locationName: 'Pantai Kelingking, Nusa Penida, Bali',
      latitude: -8.7509662,
      longitude: 115.4737158,
      price: 1850000,
      weightGram: 300,
      stock: 45,
      imageAsset: 'assets/images/promo_bali.jpg',
      description:
          'Paket wisata populer Bali mencakup fast boat Nusa Penida, tur Ubud, dokumentasi, dan welcome kit eksklusif.',
      isFeatured: true,
    ),
    TicketItem(
      id: 3,
      code: 'TKT-JAV-03',
      title: 'Explore Java: Bromo Sunrise & Borobudur',
      category: 'wisata',
      locationName: 'Gunung Bromo, Probolinggo, Jawa Timur',
      latitude: -7.9424936,
      longitude: 112.9530122,
      price: 1250000,
      weightGram: 300,
      stock: 60,
      imageAsset: 'assets/images/promo_java.jpg',
      description:
          'Perjalanan menikmati matahari terbit Gunung Bromo dengan Jeep 4x4 dan kunjungan heritage Candi Borobudur.',
      isFeatured: true,
    ),
    TicketItem(
      id: 4,
      code: 'MRC-CKR-04',
      title: 'Cakrawala Official Travel Merch Kit',
      category: 'merchandise',
      locationName: 'Warehouse Cakrawala, Bandung',
      latitude: -6.9174639,
      longitude: 107.6191228,
      price: 225000,
      weightGram: 650,
      stock: 120,
      imageAsset: 'assets/images/hero_banner_sky.jpg',
      description:
          'Paket merchandise resmi berisi totebag kanvas, tumbler stainless, lanyard tiket, dan stiker edisi terbatas. Dikirim via ekspedisi.',
      isFeatured: false,
    ),
  ];
}
