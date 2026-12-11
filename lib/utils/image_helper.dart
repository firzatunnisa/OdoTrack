import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/api_service.dart';

class ImageHelper {
  /// Picks an image from camera or gallery and returns it as a Base64 string.
  static Future<String?> pickImageAsBase64(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final XFile? file = await picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 80,
      );
      if (file == null) return null;
      final bytes = await file.readAsBytes();
      return base64Encode(bytes);
    } catch (e) {
      debugPrint('Error picking image: $e');
      return null;
    }
  }

  /// Safely converts a potential base64 string to Uint8List bytes, returning null if invalid.
  static Uint8List? decodeBase64(String? data) {
    if (data == null || data.trim().isEmpty) return null;
    try {
      String clean = data.trim();
      if (clean.contains(',')) {
        clean = clean.split(',').last;
      }
      return base64Decode(clean);
    } catch (_) {
      return null;
    }
  }

  /// Renders a network URL (/uploads/... or http...) or base64 image with a fallback widget.
  static Widget buildImage({
    required String? data,
    required Widget fallback,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
  }) {
    if (data == null || data.trim().isEmpty) return fallback;
    final trimmed = data.trim();
    if (trimmed.startsWith('/uploads/') ||
        trimmed.startsWith('http://') ||
        trimmed.startsWith('https://')) {
      final url = trimmed.startsWith('/')
          ? '${ApiService.instance.serverOrigin}$trimmed'
          : trimmed;
      return Image.network(
        url,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (_, _, _) => fallback,
      );
    }
    final bytes = decodeBase64(trimmed);
    if (bytes == null) return fallback;
    return Image.memory(
      bytes,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}
