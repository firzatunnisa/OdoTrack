import 'dart:html' as html;

void launchMapUrl(String url) {
  try {
    html.window.open(url, '_blank');
  } catch (_) {}
}
