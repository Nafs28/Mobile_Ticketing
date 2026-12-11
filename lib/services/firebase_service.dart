import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../models/user_session.dart';

/// Handler background untuk Push Notification FCM.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
  debugPrint('FCM Background Message: ${message.notification?.title}');
}

class IncomingPushMessage {
  final String title;
  final String body;
  final DateTime receivedAt;

  IncomingPushMessage({
    required this.title,
    required this.body,
    required this.receivedAt,
  });
}

class FirebaseService {
  FirebaseService._();
  static final FirebaseService instance = FirebaseService._();

  bool _isReady = false;
  bool get isFirebaseReady => _isReady;

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  String? _initError;
  String? get initError => _initError;

  final StreamController<IncomingPushMessage> _notificationController =
      StreamController<IncomingPushMessage>.broadcast();

  Stream<IncomingPushMessage> get onNotification => _notificationController.stream;

  /// Inisialisasi Firebase secara aman.
  /// Jika google-services.json / firebase_options.dart belum dipasang,
  /// aplikasi tetap berjalan normal dalam mode Demo/Fallback.
  Future<void> initialize() async {
    try {
      await Firebase.initializeApp();
      _isReady = true;
      await _setupPushNotifications();
      await GoogleSignIn.instance.initialize();
    } catch (e) {
      _isReady = false;
      _initError = e.toString();
      debugPrint('Firebase belum dikonfigurasi (berjalan dalam mode fallback): $e');
    }
  }

  Future<void> _setupPushNotifications() async {
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      // ignore: deprecated_member_use
      _fcmToken = await messaging.getToken();
      debugPrint('FCM Token: $_fcmToken');

      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
      });

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final title = message.notification?.title ?? 'Notifikasi Cakrawala';
        final body = message.notification?.body ?? 'Anda menerima pesan baru.';
        _notificationController.add(
          IncomingPushMessage(
            title: title,
            body: body,
            receivedAt: DateTime.now(),
          ),
        );
      });
    } catch (e) {
      debugPrint('Setup FCM gagal: $e');
    }
  }

  /// Registrasi dengan Email & Password (Firebase Auth + fallback demo).
  Future<UserSession> registerWithEmail({
    required String name,
    required String email,
    required String password,
  }) async {
    if (!_isReady) {
      return UserSession(
        firebaseUid: 'demo-email-${email.hashCode.abs()}',
        name: name,
        email: email,
        authProvider: 'email',
        fcmToken: _fcmToken ?? 'demo-fcm-token',
        isDemoMode: true,
      );
    }

    final cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await cred.user?.updateDisplayName(name.trim());
    final user = cred.user!;

    return UserSession(
      firebaseUid: user.uid,
      name: name.trim().isNotEmpty ? name.trim() : (user.email ?? 'Pengguna'),
      email: user.email ?? email.trim(),
      authProvider: 'email',
      fcmToken: _fcmToken,
      isDemoMode: false,
    );
  }

  /// Login dengan Email & Password (Firebase Auth + fallback demo).
  Future<UserSession> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!_isReady) {
      final fallbackName = email.split('@').first;
      return UserSession(
        firebaseUid: 'demo-email-${email.hashCode.abs()}',
        name: fallbackName,
        email: email,
        authProvider: 'email',
        fcmToken: _fcmToken ?? 'demo-fcm-token',
        isDemoMode: true,
      );
    }

    final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    final user = cred.user!;

    return UserSession(
      firebaseUid: user.uid,
      name: user.displayName?.isNotEmpty == true
          ? user.displayName!
          : (user.email?.split('@').first ?? 'Pengguna'),
      email: user.email ?? email.trim(),
      authProvider: 'email',
      fcmToken: _fcmToken,
      isDemoMode: false,
    );
  }

  /// Login dengan Akun Google (Firebase Auth + Google Sign-In v7).
  Future<UserSession> signInWithGoogle() async {
    if (!_isReady) {
      return const UserSession(
        firebaseUid: 'demo-google-user-01',
        name: 'Pengguna Google (Demo)',
        email: 'google.demo@cakrawala.id',
        authProvider: 'google',
        fcmToken: 'demo-fcm-token',
        isDemoMode: true,
      );
    }

    final googleUser = await GoogleSignIn.instance.authenticate();
    final googleAuth = googleUser.authentication;

    final credential = GoogleAuthProvider.credential(
      idToken: googleAuth.idToken,
    );

    final userCred = await FirebaseAuth.instance.signInWithCredential(credential);
    final user = userCred.user!;

    return UserSession(
      firebaseUid: user.uid,
      name: user.displayName ?? googleUser.displayName ?? 'Pengguna Google',
      email: user.email ?? googleUser.email,
      authProvider: 'google',
      fcmToken: _fcmToken,
      isDemoMode: false,
    );
  }

  /// Simulasi notifikasi lokal untuk demo presentasi.
  void emitTestNotification({required String title, required String body}) {
    _notificationController.add(
      IncomingPushMessage(
        title: title,
        body: body,
        receivedAt: DateTime.now(),
      ),
    );
  }

  Future<void> signOut() async {
    if (_isReady) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {}
      try {
        await FirebaseAuth.instance.signOut();
      } catch (_) {}
    }
  }
}
