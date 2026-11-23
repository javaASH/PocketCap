/// Where a captured payment is in its life. The strings are shared with the Kotlin side.
enum CaptureStatus {
  pending('new'), // waiting: untagged (To-tag list) or tagged from the notification but not imported yet
  imported('imported'), // turned into a spend
  dismissed('dismissed'); // not a spend (e.g. a transfer to yourself)

  const CaptureStatus(this.db);
  final String db;
}

/// A payment the phone noticed (bank SMS or payment app). Only amount, merchant and time are kept.
class Captured {
  const Captured({
    required this.id,
    required this.capturedAt,
    required this.amountPaise,
    required this.merchant,
    required this.source,
    required this.category,
  });

  final int id;
  final DateTime capturedAt; // local time
  final int amountPaise;
  final String? merchant;
  final String source; // sms, gpay, phonepe, paytm
  final String? category; // set when tagged from the notification
}
