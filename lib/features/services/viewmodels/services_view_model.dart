import 'package:flutter/foundation.dart';

import '../../../core/utils/error_text.dart';
import '../data/services_repository.dart';
import '../models/salon_service.dart';

/// Loads the service list and handles the category filter and the owner's edits.
class ServicesViewModel extends ChangeNotifier {
  ServicesViewModel({ServicesRepository? repository}) : _repository = repository ?? ServicesRepository();

  final ServicesRepository _repository;

  List<SalonService> _all = [];
  String _category = 'All';
  bool _isLoading = false;
  String? _error;
  String? _userKey = '__none__';

  static const categories = ['All', 'Hair', 'Skin', 'Makeup', 'Bridal'];

  bool get isLoading => _isLoading;
  String? get error => _error;
  String get category => _category;
  List<SalonService> get all => _all;

  /// Active services, filtered by the chosen category chip.
  List<SalonService> get visible =>
      _all.where((s) => s.isActive && (_category == 'All' || s.category == _category)).toList();

  SalonService? byId(String id) {
    for (final s in _all) {
      if (s.id == id) return s;
    }
    return null;
  }

  /// Called when the signed-in person changes (the owner sees hidden services too).
  void bindUser(String? userId) {
    if (userId == _userKey) return;
    _userKey = userId;
    Future.microtask(load);
  }

  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _all = await _repository.getAll();
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  void selectCategory(String value) {
    _category = value;
    notifyListeners();
  }

  // ---- owner actions. Each returns an error message, or null when it worked. ----

  Future<String?> setActive(String id, bool value) async {
    final s = byId(id);
    if (s == null) return null;
    try {
      await _repository.update(s.copyWith(isActive: value));
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  /// Adds (id is empty) or updates a service; optionally uploads a new photo.
  Future<String?> save(
    SalonService service, {
    Uint8List? photoBytes,
    String? photoExtension,
    String? photoMime,
  }) async {
    try {
      var saved = service;
      if (service.id.isEmpty) {
        saved = await _repository.insert(service);
      } else {
        await _repository.update(service);
      }
      if (photoBytes != null && photoExtension != null && photoMime != null) {
        final oldPath = service.photoPath;
        final path = await _repository.uploadPhoto(saved.id, photoBytes, photoExtension, photoMime);
        await _repository.setPhotoPath(saved.id, path);
        if (oldPath != null) {
          try {
            await _repository.deletePhoto(oldPath);
          } catch (_) {/* an old file we could not remove is not worth failing the save */}
        }
      }
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> remove(String id) async {
    try {
      await _repository.delete(id);
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }
}
