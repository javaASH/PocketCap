import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pocketcap/capture/capture_access.dart';
import 'package:pocketcap/screens/capture_setup_screen.dart';

class FakeAccess implements CaptureAccess {
  bool sms = false, notifications = false, grantSms = true;
  final calls = <String>[];

  @override
  Future<CaptureAccessState> status() async => CaptureAccessState(sms: sms, notifications: notifications);

  @override
  Future<bool> requestSms() async {
    calls.add('requestSms');
    if (grantSms) sms = true;
    return grantSms;
  }

  @override
  Future<void> openNotificationAccess() async => calls.add('openNotificationAccess');
}

void main() {
  late FakeAccess access;

  Future<void> pump(WidgetTester t) async {
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(home: CaptureSetupScreen(access: access)));
    await t.pumpAndSettle();
  }

  setUp(() => access = FakeAccess());

  testWidgets('explains what is read and kept before asking for anything', (t) async {
    await pump(t);
    expect(find.textContaining('amount, merchant and time'), findsOneWidget);
    expect(find.textContaining('never saves the message'), findsOneWidget);
    expect(find.textContaining('nothing leaves your phone'), findsOneWidget);
    expect(access.calls, isEmpty); // nothing requested just by opening the screen
  });

  testWidgets('allowing SMS asks Android, then shows it as on', (t) async {
    await pump(t);
    await t.tap(find.byKey(const Key('allow-sms')));
    await t.pumpAndSettle();
    expect(access.calls, ['requestSms']);
    expect(find.text('SMS: on'), findsOneWidget);
  });

  testWidgets('a refused SMS permission explains the fallback', (t) async {
    access.grantSms = false;
    await pump(t);
    await t.tap(find.byKey(const Key('allow-sms')));
    await t.pumpAndSettle();
    expect(find.textContaining('payment app notifications'), findsWidgets);
    expect(find.text('SMS: off'), findsOneWidget);
  });

  testWidgets('notification access opens Android settings', (t) async {
    await pump(t);
    await t.tap(find.byKey(const Key('open-notification-access')));
    expect(access.calls, ['openNotificationAccess']);
  });

  testWidgets('first launch: Continue finishes the intro; opened from the menu there is no Continue', (t) async {
    var done = 0;
    t.view.physicalSize = const Size(800, 2400);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        home: CaptureSetupScreen(access: access, onContinue: () => done++),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Set up automatic tracking'), findsOneWidget);
    await t.tap(find.byKey(const Key('continue')));
    expect(done, 1);

    await pump(t); // from the menu
    expect(find.byKey(const Key('continue')), findsNothing);
  });

  testWidgets('shows both as on when already allowed', (t) async {
    access
      ..sms = true
      ..notifications = true;
    await pump(t);
    expect(find.text('SMS: on'), findsOneWidget);
    expect(find.text('Payment app notifications: on'), findsOneWidget);
  });
}
