import 'dart:async';
import 'package:flutter/material.dart';
import '../models/user_session.dart';
import '../services/firebase_service.dart';
import 'explore_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  final UserSession user;
  final VoidCallback onLogout;

  const HomeShell({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _currentIndex = 0;
  final _ordersKey = GlobalKey<OrdersScreenState>();
  StreamSubscription<IncomingPushMessage>? _notifSub;

  @override
  void initState() {
    super.initState();
    _notifSub = FirebaseService.instance.onNotification.listen((msg) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 5),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                msg.title,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(msg.body),
            ],
          ),
        ),
      );
    });
  }

  @override
  void dispose() {
    _notifSub?.cancel();
    super.dispose();
  }

  void _handleOrderCreated() {
    _ordersKey.currentState?.reload();
    setState(() => _currentIndex = 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          ExploreScreen(
            user: widget.user,
            onOrderCreated: _handleOrderCreated,
          ),
          OrdersScreen(
            key: _ordersKey,
            user: widget.user,
          ),
          ProfileScreen(
            user: widget.user,
            onLogout: widget.onLogout,
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (idx) {
          setState(() => _currentIndex = idx);
          if (idx == 1) {
            _ordersKey.currentState?.reload();
          }
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.explore_outlined),
            selectedIcon: Icon(Icons.explore_rounded),
            label: 'Jelajah',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long_rounded),
            label: 'Pesanan',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
