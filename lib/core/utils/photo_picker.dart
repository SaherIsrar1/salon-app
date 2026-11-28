import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

/// A photo the owner chose, already checked (type and size) and shrunk.
class PickedPhoto {
  final Uint8List bytes;
  final String extension; // "jpg", "png" or "webp"
  final String mimeType;
  const PickedPhoto(this.bytes, this.extension, this.mimeType);
}

/// Opens the phone's gallery. Returns the photo, or throws [PhotoPickException] with a message
/// that is safe to show to the user. Returns null if the user cancelled.
Future<PickedPhoto?> pickPhoto() async {
  const maxBytes = 5 * 1024 * 1024; // keep uploads small (free plan storage)
  const allowed = {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'};

  final file = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1280, imageQuality: 80);
  if (file == null) return null;
  final ext = file.name.split('.').last.toLowerCase();
  final mime = allowed[ext];
  if (mime == null) throw const PhotoPickException('Please choose a JPG, PNG or WebP picture.');
  final bytes = await file.readAsBytes();
  if (bytes.length > maxBytes) throw const PhotoPickException('That picture is too large (max 5 MB).');
  return PickedPhoto(bytes, ext == 'jpeg' ? 'jpg' : ext, mime);
}

class PhotoPickException implements Exception {
  final String message;
  const PhotoPickException(this.message);
}
