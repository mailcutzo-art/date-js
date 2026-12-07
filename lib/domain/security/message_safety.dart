/// Why a received message may be a scam. Dating scams follow a script: move the chat off the
/// app, then ask for money. The app warns under such a message; it never hides it.
enum ScamSignal {
  /// A web link.
  link,

  /// A phone number or a handle on another messaging app.
  offPlatform,

  /// Money, payment apps, gift cards, crypto or "investment".
  money,
}

final _link = RegExp(
  r'(https?://|www\.)\S+|\b[a-z0-9-]+\.(com|net|org|io|xyz|top|link|app|me|ly|in)\b(/\S*)?',
  caseSensitive: false,
);
final _phone = RegExp(r'(\+?\d[\d\s().-]{8,}\d)');
final _offPlatform = RegExp(
  r'\b(whats\s?app|telegram|signal|snap(chat)?|kik|wechat|line id|insta(gram)?|dm me)\b',
  caseSensitive: false,
);
final _money = RegExp(
  r'\b(upi|paytm|gpay|google pay|phonepe|venmo|cash\s?app|zelle|paypal|western union|'
  r'wire|bank transfer|gift ?cards?|bitcoin|btc|crypto|usdt|forex|trading|investment|'
  r'invest|loan|send (me )?money|transfer money|otp)\b',
  caseSensitive: false,
);

Set<ScamSignal> scamSignals(String text) => {
  if (_link.hasMatch(text)) ScamSignal.link,
  if (_phone.hasMatch(text) || _offPlatform.hasMatch(text))
    ScamSignal.offPlatform,
  if (_money.hasMatch(text)) ScamSignal.money,
};

/// The warning shown under a received message with [signals], or null when it looks fine.
String? scamWarning(Set<ScamSignal> signals) {
  if (signals.contains(ScamSignal.money)) {
    return 'Never send money, gift cards or codes to someone you haven\'t met.';
  }
  if (signals.contains(ScamSignal.offPlatform)) {
    return 'Be careful moving to another app: Melt can\'t protect you there.';
  }
  if (signals.contains(ScamSignal.link)) {
    return 'Be careful with links from people you don\'t know.';
  }
  return null;
}
