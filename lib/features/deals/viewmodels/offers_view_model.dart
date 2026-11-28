import 'package:flutter/foundation.dart';

import '../../../core/utils/error_text.dart';
import '../../../core/utils/photo_picker.dart';
import '../data/offers_repository.dart';
import '../models/offer.dart';

/// Loads the offers for the Home, Deals and owner Offers screens, and lets the owner manage them.
class OffersViewModel extends ChangeNotifier {
  OffersViewModel({OffersRepository? repository}) : _repository = repository ?? OffersRepository();

  final OffersRepository _repository;
  List<Offer> _offers = [];
  bool _isLoading = false;
  String? _error;
  String? _userKey = '__none__';

  List<Offer> get offers => _offers;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /// Offers customers can use right now.
  List<Offer> get live => _offers.where((o) => o.status == OfferStatus.active).toList();

  Offer? byId(String id) {
    for (final o in _offers) {
      if (o.id == id) return o;
    }
    return null;
  }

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
      _offers = await _repository.getAll();
    } catch (e) {
      _error = friendlyError(e);
    }
    _isLoading = false;
    notifyListeners();
  }

  // ---- owner actions: each returns an error message, or null when it worked ----

  /// Adds (id is empty) or updates an offer, optionally with a new picture.
  Future<String?> save(Offer offer, {PickedPhoto? photo}) async {
    try {
      var saved = offer;
      if (offer.id.isEmpty) {
        saved = await _repository.insert(offer);
      } else {
        await _repository.update(offer);
      }
      if (photo != null) {
        final old = offer.photoPath;
        await _repository.uploadPhoto(saved.id, photo);
        if (old != null) {
          try {
            await _repository.deletePhoto(old);
          } catch (_) {/* a leftover file is harmless */}
        }
      }
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> setActive(Offer offer, bool value) async {
    try {
      await _repository.update(offer.copyWith(isActive: value));
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }

  Future<String?> remove(Offer offer) async {
    try {
      await _repository.delete(offer.id);
      if (offer.photoPath != null) {
        try {
          await _repository.deletePhoto(offer.photoPath!);
        } catch (_) {/* ignore */}
      }
      await load();
      return null;
    } catch (e) {
      return friendlyError(e);
    }
  }
}
