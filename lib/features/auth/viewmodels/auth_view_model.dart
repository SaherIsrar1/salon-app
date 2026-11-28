import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/services/push_service.dart';
import '../../../core/utils/error_text.dart';

enum UserRole { customer, owner, staff }

/// Result of a sign-in / registration attempt, so screens can show the right message.
class AuthResult {
  final bool ok;
  final bool needsEmailConfirmation;
  final String? message;
  const AuthResult({required this.ok, this.needsEmailConfirmation = false, this.message});
}

/// Knows who is signed in (Supabase Auth) and whether they are a customer or the owner
/// (read from the `profiles` table; nothing in the app can change it).
class AuthViewModel extends ChangeNotifier {
  AuthViewModel() {
    _sub = supabase.auth.onAuthStateChange.listen((data) => _onSession(data.session));
    _onSession(supabase.auth.currentSession);
  }

  StreamSubscription<AuthState>? _sub;
  Map<String, dynamic>? _profile;
  bool _restoring = true; // true while we load the saved session at app start
  bool _isLoading = false; // true while a sign-in / register button is working

  bool get isRestoring => _restoring;
  bool get isLoading => _isLoading;
  bool get isLoggedIn => _profile != null;
  String? get userId => _profile?['id'] as String?;
  UserRole get role {
    switch (_profile?['role']) {
      case 'owner':
        return UserRole.owner;
      case 'staff':
        return UserRole.staff;
      default:
        return UserRole.customer;
    }
  }

  bool get isOwner => role == UserRole.owner;
  bool get isStaff => role == UserRole.staff;

  /// Where each role lands after signing in.
  String get homeRoute => isOwner ? '/owner/dashboard' : (isStaff ? '/staff/today' : '/home');
  String get name => (_profile?['full_name'] as String?) ?? '';
  String get phone => (_profile?['phone'] as String?) ?? '';
  String get email => (_profile?['email'] as String?) ?? '';

  /// First letters of the name, e.g. "Ayesha Khan" -> "AK".
  String get initials {
    final parts = name.trim().split(' ').where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'M';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Future<void> _onSession(Session? session) async {
    if (session == null) {
      _profile = null;
      _restoring = false;
      notifyListeners();
      return;
    }
    if (_profile != null && _profile!['id'] == session.user.id) return; // just a token refresh
    try {
      _profile = await supabase.from('profiles').select().eq('id', session.user.id).single();
    } catch (_) {
      _profile = null;
    }
    _restoring = false;
    notifyListeners();
  }

  Future<AuthResult> signIn(String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      await supabase.auth.signInWithPassword(email: email.trim(), password: password);
      await _onSession(supabase.auth.currentSession);
      return const AuthResult(ok: true);
    } catch (e) {
      return AuthResult(ok: false, message: friendlyError(e));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Public registration ALWAYS creates a customer (a database trigger enforces it).
  Future<AuthResult> register(String name, String phone, String email, String password) async {
    _isLoading = true;
    notifyListeners();
    try {
      final res = await supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'full_name': name.trim(), 'phone': phone.trim()},
      );
      if (res.session == null) {
        // The project asks new users to confirm their email first.
        return const AuthResult(ok: true, needsEmailConfirmation: true);
      }
      await _onSession(res.session);
      return const AuthResult(ok: true);
    } catch (e) {
      return AuthResult(ok: false, message: friendlyError(e));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await PushService.unregister(); // stop pushes to this phone for the account that is leaving
    await supabase.auth.signOut();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
