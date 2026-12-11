import 'package:flutter/material.dart';
import '../models/ticket_model.dart';
import '../models/user_session.dart';
import '../services/api_service.dart';
import '../utils/formatters.dart';
import 'ticket_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  final UserSession user;
  final VoidCallback onOrderCreated;

  const ExploreScreen({
    super.key,
    required this.user,
    required this.onOrderCreated,
  });

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedCategory = '';
  bool _isLoading = true;
  bool _isFromServer = false;
  String? _statusNote;
  List<TicketItem> _tickets = [];

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    setState(() => _isLoading = true);
    final res = await ApiService.instance.fetchTickets(
      category: _selectedCategory,
      search: _searchCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _tickets = res.data;
      _isFromServer = res.isFromServer;
      _statusNote = res.note;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _loadTickets,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                'Cakrawala Ticketing',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(
                    'assets/images/hero_banner_sky.jpg',
                    fit: BoxFit.cover,
                  ),
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xCC0F172A)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Halo, ${widget.user.name}!',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Chip(
                        avatar: Icon(
                          _isFromServer
                              ? Icons.storage_rounded
                              : Icons.cloud_off_rounded,
                          size: 16,
                          color: _isFromServer ? Colors.green : Colors.orange,
                        ),
                        label: Text(
                          _isFromServer ? 'MySQLi Live' : 'Offline Demo',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                  if (_statusNote != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4, bottom: 8),
                      child: Text(
                        _statusNote!,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade800,
                        ),
                      ),
                    ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _searchCtrl,
                    onSubmitted: (_) => _loadTickets(),
                    decoration: InputDecoration(
                      hintText: 'Cari tiket wisata, event, atau merch...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.tune_rounded),
                        onPressed: _loadTickets,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      filled: true,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildCategoryChip('Semua', ''),
                        const SizedBox(width: 8),
                        _buildCategoryChip('Wisata', 'wisata'),
                        const SizedBox(width: 8),
                        _buildCategoryChip('Event', 'event'),
                        const SizedBox(width: 8),
                        _buildCategoryChip('Merchandise', 'merchandise'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_tickets.isEmpty)
            const SliverFillRemaining(
              child: Center(child: Text('Tidak ada tiket yang cocok.')),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              sliver: SliverList.separated(
                itemCount: _tickets.length,
                separatorBuilder: (_, _) => const SizedBox(height: 14),
                itemBuilder: (context, index) {
                  final ticket = _tickets[index];
                  return _TicketCard(
                    ticket: ticket,
                    onTap: () async {
                      final ordered = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TicketDetailScreen(
                            ticket: ticket,
                            user: widget.user,
                          ),
                        ),
                      );
                      if (ordered == true) {
                        widget.onOrderCreated();
                        _loadTickets();
                      }
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(String label, String value) {
    final selected = _selectedCategory == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) {
        setState(() => _selectedCategory = value);
        _loadTickets();
      },
    );
  }
}

class _TicketCard extends StatelessWidget {
  final TicketItem ticket;
  final VoidCallback onTap;

  const _TicketCard({required this.ticket, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 16 / 9,
                  child: Image.asset(
                    ticket.imageAsset,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(
                      color: Colors.blueGrey.shade200,
                      child: const Icon(Icons.image, size: 48),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      ticket.category.toUpperCase(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      formatRupiah(ticket.price),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ticket.title,
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: Colors.blueAccent,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          ticket.locationName,
                          style: TextStyle(
                            color: Colors.grey.shade700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      Text(
                        'Stok: ${ticket.stock}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
