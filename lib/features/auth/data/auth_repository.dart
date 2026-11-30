import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';

/// Repository untuk mengelola autentikasi user melalui Supabase Auth.
class AuthRepository {
  AuthRepository([this._client]);

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? supabase;

  User? get currentUser => _supabase.auth.currentUser;

  Session? get currentSession => _supabase.auth.currentSession;

  Stream<AuthState> get onAuthStateChange => _supabase.auth.onAuthStateChange;

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _supabase.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() {
    return _supabase.auth.signOut();
  }
}
