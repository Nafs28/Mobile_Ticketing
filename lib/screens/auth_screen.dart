import 'package:flutter/material.dart';
import '../models/user_session.dart';
import '../services/api_service.dart';
import '../services/firebase_service.dart';

class AuthScreen extends StatefulWidget {
  final ValueChanged<UserSession> onAuthenticated;

  const AuthScreen({super.key, required this.onAuthenticated});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();

  bool _isRegister = false;
  bool _isLoading = false;
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitEmailAuth() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isLoading = true;
      _errorText = null;
    });
    try {
      final session = _isRegister
          ? await FirebaseService.instance.registerWithEmail(
              name: _nameCtrl.text.trim(),
              email: _emailCtrl.text.trim(),
              password: _passwordCtrl.text,
            )
          : await FirebaseService.instance.signInWithEmail(
              email: _emailCtrl.text.trim(),
              password: _passwordCtrl.text,
            );
      final synced = await ApiService.instance.syncUser(session);
      if (mounted) widget.onAuthenticated(synced);
    } catch (e) {
      setState(() => _errorText = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _isLoading = true;
      _errorText = null;
    });
    try {
      final session = await FirebaseService.instance.signInWithGoogle();
      final synced = await ApiService.instance.syncUser(session);
      if (mounted) widget.onAuthenticated(synced);
    } catch (e) {
      setState(() => _errorText = 'Google Sign-In gagal: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFirebaseLive = FirebaseService.instance.isFirebaseReady;
    final theme = Theme.of(context);

    return Scaffold(
      body: Stack(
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
                colors: [
                  Color(0xAA0F172A),
                  Color(0xEE0F172A),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.airplane_ticket_rounded,
                        size: 56,
                        color: Color(0xFF38BDF8),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'CAKRAWALA',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Marketing & Ticketing App',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: isFirebaseLive
                              ? Colors.green.withValues(alpha: 0.2)
                              : Colors.amber.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isFirebaseLive
                                ? Colors.greenAccent
                                : Colors.amberAccent,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isFirebaseLive
                                  ? Icons.cloud_done_rounded
                                  : Icons.info_outline_rounded,
                              size: 18,
                              color: isFirebaseLive
                                  ? Colors.greenAccent
                                  : Colors.amberAccent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isFirebaseLive
                                    ? 'Firebase Auth & Push Notification Aktif'
                                    : 'Mode Demo (pasang google-services.json untuk Firebase Live)',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Card(
                        elevation: 8,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Form(
                            key: _formKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                SegmentedButton<bool>(
                                  segments: const [
                                    ButtonSegment(
                                      value: false,
                                      label: Text('Masuk'),
                                      icon: Icon(Icons.login_rounded),
                                    ),
                                    ButtonSegment(
                                      value: true,
                                      label: Text('Daftar'),
                                      icon: Icon(Icons.person_add_rounded),
                                    ),
                                  ],
                                  selected: {_isRegister},
                                  onSelectionChanged: (set) {
                                    setState(() {
                                      _isRegister = set.first;
                                      _errorText = null;
                                    });
                                  },
                                ),
                                const SizedBox(height: 18),
                                if (_isRegister) ...[
                                  TextFormField(
                                    controller: _nameCtrl,
                                    decoration: const InputDecoration(
                                      labelText: 'Nama Lengkap',
                                      prefixIcon: Icon(Icons.person_outline),
                                      border: OutlineInputBorder(),
                                    ),
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Nama wajib diisi'
                                            : null,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                TextFormField(
                                  controller: _emailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  decoration: const InputDecoration(
                                    labelText: 'Email',
                                    prefixIcon: Icon(Icons.email_outlined),
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (v) =>
                                      (v == null || !v.contains('@'))
                                          ? 'Masukkan email yang valid'
                                          : null,
                                ),
                                const SizedBox(height: 12),
                                TextFormField(
                                  controller: _passwordCtrl,
                                  obscureText: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Password',
                                    prefixIcon: Icon(Icons.lock_outline),
                                    border: OutlineInputBorder(),
                                  ),
                                  validator: (v) => (v == null || v.length < 6)
                                      ? 'Minimal 6 karakter'
                                      : null,
                                ),
                                if (_errorText != null) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    _errorText!,
                                    style: const TextStyle(
                                      color: Colors.redAccent,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 18),
                                FilledButton(
                                  onPressed:
                                      _isLoading ? null : _submitEmailAuth,
                                  style: FilledButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                    ),
                                  ),
                                  child: _isLoading
                                      ? const SizedBox(
                                          height: 20,
                                          width: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : Text(
                                          _isRegister
                                              ? 'Daftar dengan Email'
                                              : 'Masuk dengan Email',
                                        ),
                                ),
                                const SizedBox(height: 12),
                                const Row(
                                  children: [
                                    Expanded(child: Divider()),
                                    Padding(
                                      padding:
                                          EdgeInsets.symmetric(horizontal: 10),
                                      child: Text(
                                        'atau',
                                        style: TextStyle(fontSize: 12),
                                      ),
                                    ),
                                    Expanded(child: Divider()),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                OutlinedButton.icon(
                                  onPressed:
                                      _isLoading ? null : _signInWithGoogle,
                                  icon: const Icon(Icons.g_mobiledata, size: 28),
                                  label: const Text('Lanjutkan dengan Google'),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
