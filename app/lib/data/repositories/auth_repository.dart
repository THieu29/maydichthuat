enum OAuthProvider { google, github }

abstract interface class AuthRepository {
  String? get userId;
  Stream<String?> get userChanges;
  Future<void> signIn(String email, String password);
  Future<bool> signUp(String email, String password);
  Future<void> signInWithOAuth(OAuthProvider provider);
  Future<void> signOut();
}
