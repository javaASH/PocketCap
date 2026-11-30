import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/capture/capture_access.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // What MainActivity.kt sends when a payment is captured or tagged while the app runs.
  Future<void> nativeCalls(String method) async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.handlePlatformMessage(
      'pocketcap/capture',
      const StandardMethodCodec().encodeMethodCall(MethodCall(method)),
      (_) {},
    );
  }

  test('a capture while the app is running reaches the listener', () async {
    var heard = 0;
    PlatformCaptureAccess.listen(() => heard++);
    await nativeCalls('capturedChanged');
    await nativeCalls('capturedChanged');
    expect(heard, 2);
  });

  test('unknown platform calls are ignored', () async {
    var heard = 0;
    PlatformCaptureAccess.listen(() => heard++);
    await nativeCalls('somethingElse');
    expect(heard, 0);
  });
}
