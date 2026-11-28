import 'package:flutter/foundation.dart';

import '../../../core/config/supabase_client.dart';
import '../../../core/utils/error_text.dart';
import '../models/staff_member.dart';

/// Owner side: the list of staff, adding and removing them.
/// (A staff member's own panel uses the appointments view model instead.)
class StaffViewModel extends ChangeNotifier {
  List<StaffMember> _staff = [];
  bool _isLoading = false;
  String? _error;
  String? _userKey = '__none__';

  List<StaffMember> get staff => _staff;
  List<StaffMember> get active => _staff.where((s) => s.isActive).toList();
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Only the owner can read the whole staff list, so load it only for the owner.
  void bindUser(String? userId, {required bool isOwner}) {
    final key = isOwner ? userId : null;
    if (key == _userKey) return;
    _userKey = key;
    Future.microtask(() {
      _staff = [];
      notifyListeners();
      if (key != null) load();
    });
  }

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final rows = await supabase.from('staff_members').select().order('name', ascending: true);
      _staff = rows.map(StaffMember.fromMap).toList();
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  /// The person must already have registered in the app. Returns an error message or null.
  Future<String?> add(String email, String specialty) async {
    try {
      await supabase.rpc('add_staff', params: {'p_email': email.trim(), 'p_specialty': specialty.trim()});
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> remove(String staffId) async {
    try {
      await supabase.rpc('remove_staff', params: {'p_staff_id': staffId});
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }
}
