import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('com.example.odotrack/launcher');

void launchMapUrl(String url) {
  _channel.invokeMethod('launchUrl', {'url': url}).catchError((_) {});
}
