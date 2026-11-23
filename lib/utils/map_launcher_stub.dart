import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('com.example.odotrack/launcher');

/// Launches a URL or intent on native platforms (Android / iOS).
/// Opens Google Maps for web/maps URLs and opens the Phone Dialer for tel: URLs.
void launchMapUrl(String url) {
  _channel.invokeMethod('launchUrl', {'url': url}).catchError((_) {});
}
