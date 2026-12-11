class UserSession {
  final int? dbUserId;
  final String firebaseUid;
  final String name;
  final String email;
  final String authProvider; // 'email' | 'google'
  final String? fcmToken;
  final bool isDemoMode;

  const UserSession({
    this.dbUserId,
    required this.firebaseUid,
    required this.name,
    required this.email,
    required this.authProvider,
    this.fcmToken,
    this.isDemoMode = false,
  });

  UserSession copyWith({
    int? dbUserId,
    String? fcmToken,
  }) {
    return UserSession(
      dbUserId: dbUserId ?? this.dbUserId,
      firebaseUid: firebaseUid,
      name: name,
      email: email,
      authProvider: authProvider,
      fcmToken: fcmToken ?? this.fcmToken,
      isDemoMode: isDemoMode,
    );
  }
}
