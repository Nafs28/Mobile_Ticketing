import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../config/app_config.dart';
import '../models/user_session.dart';
import '../services/firebase_service.dart';

class ProfileScreen extends StatefulWidget {
  final UserSession user;
  final VoidCallback onLogout;

  const ProfileScreen({
    super.key,
    required this.user,
    required this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _urlCtrl;

  @override
  void initState() {
    super.initState();
    _urlCtrl = TextEditingController(text: AppConfig.apiBaseUrl);
  }

  @override
  void dispose() {
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveServerUrl() async {
    final text = _urlCtrl.text.trim();
    if (text.isEmpty) return;
    await AppConfig.setApiBaseUrl(text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('URL Backend disimpan: ${AppConfig.apiBaseUrl}')),
    );
    setState(() {});
  }

  Future<void> _openAdminDashboard() async {
    final uri = Uri.parse(AppConfig.adminDashboardUrl);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuka ${AppConfig.adminDashboardUrl}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final fcmToken =
        FirebaseService.instance.fcmToken ?? widget.user.fcmToken ?? 'Belum tersedia';
    final isFirebaseLive = FirebaseService.instance.isFirebaseReady;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil & Pengaturan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: CircleAvatar(
                radius: 26,
                child: Text(
                  widget.user.name.isNotEmpty
                      ? widget.user.name[0].toUpperCase()
                      : 'C',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              title: Text(
                widget.user.name,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${widget.user.email}\nProvider: ${widget.user.authProvider.toUpperCase()}',
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 16),

          // Kartu Firebase Auth & Push Notification (Poin 1)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.notifications_active_outlined),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Firebase & Push Notification (FCM)',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Chip(
                        label: Text(isFirebaseLive ? 'Live' : 'Demo'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'FCM Token:',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 4),
                  SelectableText(
                    fcmToken,
                    style: const TextStyle(fontSize: 11.5, fontFamily: 'monospace'),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: fcmToken));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('FCM Token disalin.')),
                          );
                        },
                        icon: const Icon(Icons.copy, size: 16),
                        label: const Text('Salin Token'),
                      ),
                      FilledButton.tonalIcon(
                        onPressed: () {
                          FirebaseService.instance.emitTestNotification(
                            title: 'Promo Cakrawala 25%!',
                            body:
                                'Notifikasi Push FCM berhasil diterima di aplikasi.',
                          );
                        },
                        icon: const Icon(Icons.campaign_outlined, size: 18),
                        label: const Text('Tes Notifikasi'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Kartu Server PHP MySQLi & Admin Dashboard Web (Poin 2 & 3)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.dns_outlined),
                      SizedBox(width: 8),
                      Text(
                        'Backend PHP MySQLi & Admin Web',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _urlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Base URL Server PHP (XAMPP/Laragon)',
                      hintText: 'http://10.0.2.2/marketing_ticketing',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: _saveServerUrl,
                          child: const Text('Simpan URL'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _openAdminDashboard,
                          icon: const Icon(Icons.admin_panel_settings_outlined),
                          label: const Text('Admin Web'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () async {
              await FirebaseService.instance.signOut();
              widget.onLogout();
            },
            icon: const Icon(Icons.logout_rounded, color: Colors.red),
            label: const Text(
              'Keluar Akun',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
