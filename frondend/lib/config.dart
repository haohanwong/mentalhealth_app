import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class AppConfig {
  static const String localBaseUrl = "http://127.0.0.1:8000";
  static const String emulatorBaseUrl = "http://10.0.2.2:8000";
  static const String deviceBaseUrl = "http://10.10.6.135:8000";

  static const bool useRealDevice = true; 
  static String get baseUrl {
    if (kIsWeb) {
      return localBaseUrl;
    }

    if (Platform.isAndroid) {
      return useRealDevice ? deviceBaseUrl : emulatorBaseUrl;
    }

    if (Platform.isIOS) {
      return localBaseUrl;
    }

    return localBaseUrl;
  }
}