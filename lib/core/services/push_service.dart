import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../firebase_options.dart';
import '../config/supabase_client.dart';

/// Push notifications: asks permission, gets this phone's Firebase token and
/// saves it in Supabase for whoever is signed in. A Supabase Edge Function then
/// sends the push whenever a row is added to `notifications`.
class PushService {
  static bool _ready = false;

  static Future<void> init() async {
    try {
      await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
      _ready = true;
      FirebaseMessaging.instance.onTokenRefresh.listen(_save);
      // Save the token each time somebody signs in (including a restored session).
      supabase.auth.onAuthStateChange.listen((data) {
        if (data.session != null) register();
      });
      if (supabase.auth.currentSession != null) register();
    } catch (e) {
      debugPrint('Push notifications are off: $e'); // the app still works without them
    }
  }

  static Future<void> register() async {
    if (!_ready) return;
    try {
      await FirebaseMessaging.instance.requestPermission();
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await _save(token);
    } catch (e) {
      debugPrint('Could not register for push: $e');
    }
  }

  static Future<void> _save(String token) async {
    if (supabase.auth.currentSession == null) return;
    try {
      await supabase.rpc('register_device_token', params: {'p_token': token});
    } on PostgrestException catch (e) {
      debugPrint('Saving push token failed: ${e.message}');
    }
  }

  /// Call before signing out so the previous user stops getting this phone's pushes.
  static Future<void> unregister() async {
    if (!_ready) return;
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null) await supabase.from('device_tokens').delete().eq('token', token);
    } catch (_) {}
  }
}
