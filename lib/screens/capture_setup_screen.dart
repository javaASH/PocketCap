import 'package:flutter/material.dart';

import '../capture/capture_access.dart';
import '../ui/theme.dart';

/// Explains automatic tracking before any permission is requested (Google Play's prominent
/// disclosure), then lets the user switch on SMS and/or payment-app notification reading.
class CaptureSetupScreen extends StatefulWidget {
  const CaptureSetupScreen({super.key, required this.access, this.onContinue});
  final CaptureAccess access;

  /// Set on first launch: shows a Continue button instead of a back arrow.
  final VoidCallback? onContinue;

  @override
  State<CaptureSetupScreen> createState() => _CaptureSetupScreenState();
}

class _CaptureSetupScreenState extends State<CaptureSetupScreen> {
  CaptureAccessState? state;
  bool smsRefused = false;
  // Re-check when the user comes back from Android's notification-access settings.
  late final _lifecycle = AppLifecycleListener(onResume: _load);

  @override
  void initState() {
    super.initState();
    _lifecycle.hashCode;
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final s = await widget.access.status();
    if (mounted) setState(() => state = s);
  }

  Future<void> _allowSms() async {
    final granted = await widget.access.requestSms();
    if (!mounted) return;
    setState(() => smsRefused = !granted);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = state;

    Widget point(IconData icon, String text) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 12,
      children: [
        Icon(icon, size: 20, color: Brand.good),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
      ],
    );

    Widget status(String label, bool on) => Row(
      spacing: 8,
      children: [
        Icon(on ? Icons.check_circle : Icons.radio_button_unchecked, size: 20, color: on ? Brand.good : theme.colorScheme.onSurfaceVariant),
        Text('$label: ${on ? 'on' : 'off'}', style: theme.textTheme.titleMedium),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.onContinue == null ? 'Automatic tracking' : 'Set up automatic tracking'),
        automaticallyImplyLeading: widget.onContinue == null,
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 14,
                  children: [
                    Text('How it works', style: theme.textTheme.titleLarge),
                    Text(
                      'When you pay, PocketCap reads the bank SMS or the GPay, PhonePe or Paytm notification '
                      'and asks you what the payment was, so you never forget where your money went.',
                      style: theme.textTheme.bodyLarge,
                    ),
                    point(Icons.inventory_2_outlined, 'It keeps only the amount, merchant and time of each payment.'),
                    point(Icons.visibility_off_outlined, 'It never saves the message itself, and ignores OTPs and offers.'),
                    point(Icons.phone_android, 'Your data stays here: nothing leaves your phone.'),
                    point(Icons.edit_outlined, 'Both are optional. You can always add spends by hand.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    if (s != null) status('SMS', s.sms),
                    Text('Reads new bank SMS as they arrive. Your existing messages are never read.', style: theme.textTheme.bodySmall),
                    if (smsRefused)
                      Text(
                        "Android didn't allow SMS. You can still use payment app notifications below, or turn SMS on "
                        'later in Settings → Apps → PocketCap → Permissions.',
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.error),
                      ),
                    if (s == null || !s.sms)
                      FilledButton(key: const Key('allow-sms'), onPressed: _allowSms, child: const Text('Allow bank SMS')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 12,
                  children: [
                    if (s != null) status('Payment app notifications', s.notifications),
                    Text(
                      'Reads GPay, PhonePe and Paytm payment notifications. In the list that opens, find PocketCap and switch it on.',
                      style: theme.textTheme.bodySmall,
                    ),
                    OutlinedButton(
                      key: const Key('open-notification-access'),
                      onPressed: widget.access.openNotificationAccess,
                      child: Text(s?.notifications == true ? 'Manage notification access' : 'Open notification access'),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Tip: so your phone never pauses tracking, set Settings → Apps → PocketCap → Battery → Unrestricted.',
              style: theme.textTheme.bodySmall,
            ),
            if (widget.onContinue != null) ...[
              const SizedBox(height: 20),
              FilledButton(key: const Key('continue'), onPressed: widget.onContinue, child: const Text('Continue')),
              const SizedBox(height: 6),
              Text('You can change this any time from the menu.', textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
