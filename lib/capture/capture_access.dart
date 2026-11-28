import 'package:flutter/services.dart';

class CaptureAccessState {
  const CaptureAccessState({required this.sms, required this.notifications});
  final bool sms; // RECEIVE_SMS granted
  final bool notifications; // notification access switched on for PocketCap
}

/// Permissions for automatic payment capture. The Android side is MainActivity.kt ("pocketcap/capture").
abstract class CaptureAccess {
  Future<CaptureAccessState> status();
  Future<bool> requestSms();
  Future<void> openNotificationAccess();
}

class PlatformCaptureAccess implements CaptureAccess {
  static const _channel = MethodChannel('pocketcap/capture');

  /// [onCapturedChanged] runs when a payment is captured or tagged while the app is running
  /// (sent by MainActivity.kt), so the To-tag list updates without reopening the app.
  static void listen(void Function() onCapturedChanged) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'capturedChanged') onCapturedChanged();
    });
  }

  // Any platform failure reads as "off": the app keeps working with manual entry.
  @override
  Future<CaptureAccessState> status() async {
    try {
      final m = await _channel.invokeMapMethod<String, bool>('status');
      return CaptureAccessState(sms: m?['sms'] ?? false, notifications: m?['notifications'] ?? false);
    } on PlatformException {
      return const CaptureAccessState(sms: false, notifications: false);
    } on MissingPluginException {
      return const CaptureAccessState(sms: false, notifications: false);
    }
  }

  @override
  Future<bool> requestSms() async {
    try {
      return await _channel.invokeMethod<bool>('requestSms') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<void> openNotificationAccess() async {
    try {
      await _channel.invokeMethod<void>('openNotificationAccess');
    } on PlatformException {
      // settings screen unavailable; the setup screen still explains where to find it
    } on MissingPluginException {
      // not on Android
    }
  }
}
