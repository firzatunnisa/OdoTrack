import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

const MethodChannel _nativeChannel = MethodChannel('com.example.odotrack/launcher');

/// Launches a URL (Google Maps or tel:) across Web and Android / HP.
Future<bool> launchMapUrl(String url) async {
  // 1. Try with url_launcher (Standard external application mode)
  try {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  } catch (_) {}

  // 2. Native Android Intent fallback via MethodChannel
  try {
    final result = await _nativeChannel.invokeMethod<bool>('launchUrl', {'url': url});
    if (result == true) return true;
  } catch (_) {}

  // 3. Fallback platform default
  try {
    final uri = Uri.parse(url);
    return await launchUrl(uri, mode: LaunchMode.platformDefault);
  } catch (_) {
    return false;
  }
}
