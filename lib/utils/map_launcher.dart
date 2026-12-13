import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

const MethodChannel _nativeChannel = MethodChannel('com.example.odotrack/launcher');

Future<bool> launchMapUrl(String url) async {

  try {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  } catch (_) {}

  try {
    final result = await _nativeChannel.invokeMethod<bool>('launchUrl', {'url': url});
    if (result == true) return true;
  } catch (_) {}

  try {
    final uri = Uri.parse(url);
    return await launchUrl(uri, mode: LaunchMode.platformDefault);
  } catch (_) {
    return false;
  }
}
