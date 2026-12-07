/// Who signed in, and whether they still have to finish profile setup.
class AuthResult {
  const AuthResult({required this.userId, required this.onboarded});

  final String userId;
  final bool onboarded;
}

/// Sign-in and the stored session. The demo implementation accepts [kDemoOtp].
abstract interface class AuthRepository {
  Future<void> requestOtp(String phone);

  /// The new session, or null when [code] is wrong.
  Future<AuthResult?> verifyOtp(String phone, String code);

  Future<AuthResult> signInWithGoogle();

  /// The session saved on this device, or null when signed out.
  Future<AuthResult?> restore();

  Future<void> signOut();
}

const String kDemoOtp = '123456';
