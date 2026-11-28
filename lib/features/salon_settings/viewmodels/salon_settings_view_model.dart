import 'package:flutter/foundation.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';
import '../models/salon_settings.dart';

/// Salon details and booking rules. Everyone can read them (even before signing in);
/// only the owner can change them (enforced by the database).
class SalonSettingsViewModel extends ChangeNotifier {
  SalonSettingsViewModel() {
    load();
  }

  SalonSettings _settings = const SalonSettings();
  bool _isLoading = false;
  String? _error;

  SalonSettings get settings => _settings;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    _isLoading = true;
    notifyListeners();
    try {
      final row = await supabase.from('salon_settings').select().eq('id', 1).single();
      _settings = SalonSettings.fromMap(row);
      _error = null;
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Returns an error message, or null when saved.
  Future<String?> save(SalonSettings updated) async {
    try {
      await supabase.from('salon_settings').update(updated.toUpdateMap()).eq('id', 1);
      _settings = updated;
      notifyListeners();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }
}
