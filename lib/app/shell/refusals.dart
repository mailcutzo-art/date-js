import '../../data/api/api_client.dart';

/// What a toast says when Melt refused an action on purpose (a guardrail), rather than
/// because the network failed. Null for anything else: the caller shows the offline toast.
({String title, String description})? refusalMessage(
  Object error, {
  DateTime? now,
}) {
  if (error is! ApiException) return null;
  final when = error.retryAt == null
      ? null
      : formatRetry(error.retryAt!, now ?? DateTime.now());
  final retry = when == null ? '' : ' Try again $when.';
  return switch (error.code) {
    'rate_limited' => (
      title: 'Slow down a little',
      description: '${error.message}$retry',
    ),
    'spam_suspected' => (
      title: 'Message not sent',
      description:
          'It looks like the same message went to many people. Write '
          'something personal instead.',
    ),
    'like_limit' => (
      title: 'That\'s all your likes for today',
      description: 'More likes ${when ?? 'tomorrow'}. Premium has no limit.',
    ),
    'location_cooldown' => (
      title: 'Location already updated today',
      description: 'You can update it once a day.$retry',
    ),
    'location_mocked' => (
      title: 'Fake location detected',
      description: 'Turn off mock-location apps and share your real location.',
    ),
    'location_implausible' => (
      title: 'Location could not be updated',
      description: '${error.message}$retry',
    ),
    'location_required' => (
      title: 'Share your location first',
      description: 'Melt uses it to show people near you.',
    ),
    'otp_locked' => (
      title: 'Too many wrong codes',
      description: 'For your safety, sign-in is paused.$retry',
    ),
    'invalid_phone' => (
      title: 'Check your number',
      description: 'That phone number doesn\'t look right.',
    ),
    'device_suspicious' => (
      title: 'Sign-in paused on this device',
      description:
          'Too many accounts or sign-ins on this device. Contact support '
          'if this is a mistake.',
    ),
    'device_not_allowed' || 'device_required' => (
      title: 'This device isn\'t supported',
      description:
          'Melt doesn\'t run on emulators, rooted or modified devices.',
    ),
    'already_opened' => (
      title: 'Already opened',
      description: 'View-once photos and videos can be opened one time only.',
    ),
    _ when error.status == 422 || error.status == 429 => (
      title: 'Not allowed right now',
      description: error.message,
    ),
    _ => null,
  };
}

/// "in 5 min", "at 3:30 PM", "tomorrow at 9:05 AM", "on 12 Oct".
String formatRetry(DateTime at, DateTime now) {
  final wait = at.difference(now);
  if (wait.inMinutes < 1) return 'in a moment';
  if (wait.inMinutes < 60) return 'in ${wait.inMinutes} min';
  String clock(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return '$h:${t.minute.toString().padLeft(2, '0')} '
        '${t.hour >= 12 ? 'PM' : 'AM'}';
  }

  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(at.year, at.month, at.day);
  final days = day.difference(today).inDays;
  if (days == 0) return 'at ${clock(at)}';
  if (days == 1) return 'tomorrow at ${clock(at)}';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return 'on ${at.day} ${months[at.month - 1]}';
}
