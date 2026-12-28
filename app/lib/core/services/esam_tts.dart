import 'package:flutter/services.dart';

class EsamTts {
  static const _channel = MethodChannel('com.esam.esam/tts');
  VoidCallback? _onDone;

  EsamTts() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onDone') {
        _onDone?.call();
      }
    });
  }

  void setCompletionHandler(VoidCallback handler) {
    _onDone = handler;
  }

  Future<void> speak(String text) async {
    try {
      await _channel.invokeMethod('speak', {'text': text});
    } catch (_) {}
  }

  Future<void> stop() async {
    try {
      await _channel.invokeMethod('stop');
    } catch (_) {}
  }
}
