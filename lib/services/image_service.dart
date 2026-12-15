import 'dart:convert';

import 'package:image_picker/image_picker.dart';

class ImageService {
  final ImagePicker _picker = ImagePicker();

  /// Retourne l'image compressée en base64, ou null si l'utilisateur annule.
  Future<String?> pickBase64(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 800,
      maxHeight: 800,
      imageQuality: 60,
    );
    if (file == null) return null;
    final bytes = await file.readAsBytes();
    if (bytes.length > 400 * 1024) {
      throw Exception('Image trop volumineuse');
    }
    return base64Encode(bytes);
  }
}
