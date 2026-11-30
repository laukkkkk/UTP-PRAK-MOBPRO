import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';

/// Provider state autentikasi yang memantau sesi Supabase Auth.
class AuthProvider extends ChangeNotifier {
  AuthProvider({
    AuthRepository? repository,
    bool listenAuthChanges = true,
  }) : _repository = repository ?? AuthRepository() {
    if (listenAuthChanges) {
      _init();
    }
  }

  final AuthRepository _repository;
  StreamSubscription<AuthState>? _authSubscription;

  User? _user;
  Session? _session;
  bool _isLoading = false;
  String? _errorMessage;

  User? get user => _user;
  Session? get session => _session;
  bool get isAuthenticated => _session != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  void _init() {
    _session = _repository.currentSession;
    _user = _repository.currentUser;

    _authSubscription = _repository.onAuthStateChange.listen((authState) {
      _session = authState.session;
      _user = authState.session?.user;
      notifyListeners();
    });
  }

  /// Masuk dengan email dan password. Mengembalikan `true` jika berhasil.
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final response = await _repository.signIn(
        email: email.trim(),
        password: password,
      );
      _session = response.session;
      _user = response.user ?? response.session?.user;
      return _session != null;
    } on AuthException catch (e) {
      _errorMessage = _mapAuthError(e.message);
      return false;
    } catch (_) {
      _errorMessage =
          'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Keluar dari akun yang sedang aktif.
  Future<void> signOut() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.signOut();
      _session = null;
      _user = null;
    } catch (_) {
      _errorMessage = 'Gagal keluar dari akun. Coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  static String _mapAuthError(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login credentials') ||
        lower.contains('invalid_credentials')) {
      return 'Email atau password salah.';
    }
    if (lower.contains('email not confirmed')) {
      return 'Email belum dikonfirmasi.';
    }
    if (lower.contains('too many requests') || lower.contains('rate limit')) {
      return 'Terlalu banyak percobaan. Coba lagi beberapa saat.';
    }
    return 'Gagal masuk. Periksa kembali email dan password Anda.';
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
