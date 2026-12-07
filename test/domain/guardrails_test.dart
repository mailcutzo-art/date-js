import 'package:date_js/domain/models/geo.dart';
import 'package:date_js/domain/security/guardrails.dart';
import 'package:date_js/domain/security/message_safety.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late DateTime now;
  late Guardrails guard;

  setUp(() {
    now = DateTime(2026, 10, 14, 12);
    guard = Guardrails(clock: () => now);
  });

  Matcher refused(String code) =>
      throwsA(isA<GuardrailViolation>().having((e) => e.code, 'code', code));

  const device = 'device-0123456789abcdef';

  group('device', () {
    test('needs an id and refuses flagged devices', () {
      expect(() => guard.checkDevice(null, {}), refused('device_required'));
      expect(
        () => guard.checkDevice(device, {DeviceFlag.emulator}),
        refused('device_not_allowed'),
      );
      expect(
        () => guard.checkDevice(device, {DeviceFlag.compromised}),
        refused('device_not_allowed'),
      );
      guard.checkDevice(device, {});
      // Development servers may let emulators in, never rooted phones.
      guard.checkDevice(device, {DeviceFlag.emulator}, allowEmulators: true);
      expect(
        () => guard.checkDevice(device, {
          DeviceFlag.emulator,
          DeviceFlag.hooked,
        }, allowEmulators: true),
        refused('device_not_allowed'),
      );
    });

    test('flags round-trip through the header', () {
      expect(
        DeviceFlag.decode(
          DeviceFlag.encode({DeviceFlag.emulator, DeviceFlag.debugger}),
        ),
        {DeviceFlag.emulator, DeviceFlag.debugger},
      );
      expect(DeviceFlag.decode('nonsense, emulator'), {DeviceFlag.emulator});
      expect(DeviceFlag.decode(null), isEmpty);
    });

    test('a fourth account on one device marks it suspicious', () {
      guard
        ..signIn(device, 'a')
        ..signIn(device, 'b')
        ..signIn(device, 'c');
      expect(() => guard.signIn(device, 'd'), refused('device_suspicious'));
      // Paused for everyone, including the earlier accounts.
      expect(() => guard.signIn(device, 'a'), refused('device_suspicious'));
      expect(() => guard.checkDevice(device, {}), refused('device_suspicious'));
      expect(guard.flagged['a'], contains('shared_device'));
      guard.signIn('another-device-000000', 'a');
    });

    test('signing in and out over and over marks it suspicious', () {
      for (var i = 0; i < 6; i++) {
        guard.signIn(device, 'a');
      }
      expect(() => guard.signIn(device, 'a'), refused('device_suspicious'));
    });

    test('the sign-in window slides', () {
      for (var i = 0; i < 6; i++) {
        guard.signIn(device, 'a');
      }
      now = now.add(const Duration(days: 1, minutes: 1));
      guard.signIn(device, 'a');
    });
  });

  group('OTP', () {
    test('three codes per number in ten minutes', () {
      for (var i = 0; i < 3; i++) {
        guard.otpRequest('+911', device);
      }
      expect(() => guard.otpRequest('+911', device), refused('rate_limited'));
      now = now.add(const Duration(minutes: 11));
      guard.otpRequest('+911', device);
    });

    test('five codes per device an hour, across numbers', () {
      for (var i = 0; i < 5; i++) {
        guard.otpRequest('+91$i', device);
      }
      expect(() => guard.otpRequest('+919', device), refused('rate_limited'));
    });

    test('five wrong codes lock the number for 15 minutes', () {
      for (var i = 0; i < 5; i++) {
        guard
          ..otpAttempt('+911')
          ..otpResult('+911', correct: false);
      }
      expect(
        () => guard.otpAttempt('+911'),
        throwsA(
          isA<GuardrailViolation>()
              .having((e) => e.code, 'code', 'otp_locked')
              .having(
                (e) => e.retryAt,
                'retryAt',
                now.add(const Duration(minutes: 15)),
              ),
        ),
      );
      now = now.add(const Duration(minutes: 16));
      guard.otpAttempt('+911');
    });

    test('a right code resets the count', () {
      for (var i = 0; i < 4; i++) {
        guard.otpResult('+911', correct: false);
      }
      guard.otpResult('+911', correct: true);
      guard.otpResult('+911', correct: false);
      guard.otpAttempt('+911');
    });
  });

  group('messages', () {
    test('30 a minute', () {
      for (var i = 0; i < 30; i++) {
        guard.message('u', 'c1', 'hi $i');
      }
      expect(
        () => guard.message('u', 'c1', 'one more'),
        refused('rate_limited'),
      );
      now = now.add(const Duration(minutes: 1, seconds: 1));
      guard.message('u', 'c1', 'one more');
    });

    test('the same long text to five people is spam', () {
      const pitch = 'Hey! Check out my profile on another site, link in bio';
      for (var i = 0; i < 4; i++) {
        guard.message('u', 'c$i', pitch);
      }
      // Punctuation and case do not make it different.
      expect(
        () => guard.message(
          'u',
          'c9',
          'hey check out my profile on another site link in bio!!',
        ),
        refused('spam_suspected'),
      );
      expect(guard.flagged['u'], contains('copy_paste_spam'));
    });

    test('short greetings to many people are fine', () {
      for (var i = 0; i < 10; i++) {
        guard.message('u', 'c$i', 'Hi there!');
      }
    });
  });

  group('swipes', () {
    test('100 likes a day for free members, unlimited for premium', () {
      for (var i = 0; i < 100; i++) {
        if (i % 50 == 0) now = now.add(const Duration(minutes: 2));
        guard.swipe('u', like: true);
      }
      expect(() => guard.swipe('u', like: true), refused('like_limit'));
      guard
        ..swipe('u', like: false)
        ..swipe('u', like: true, premium: true);
    });

    test('more than 60 a minute is a bot', () {
      for (var i = 0; i < 60; i++) {
        guard.swipe('u', like: false);
      }
      expect(() => guard.swipe('u', like: false), refused('rate_limited'));
      expect(guard.flagged['u'], contains('swipe_bot'));
    });
  });

  group('location', () {
    const bengaluru = GeoPoint(12.9716, 77.5946);
    const mysuru = GeoPoint(12.2958, 76.6394);
    const london = GeoPoint(51.5072, -0.1276);

    test('once a day, rounded to about a kilometre', () {
      final fix = guard.location('u', bengaluru);
      expect(fix.point, const GeoPoint(12.97, 77.59));
      expect(guard.nextLocationUpdate('u'), now.add(const Duration(hours: 24)));
      now = now.add(const Duration(hours: 3));
      expect(
        () => guard.location('u', mysuru),
        throwsA(
          isA<GuardrailViolation>()
              .having((e) => e.code, 'code', 'location_cooldown')
              .having(
                (e) => e.retryAt,
                'retryAt',
                now.add(const Duration(hours: 21)),
              ),
        ),
      );
      now = now.add(const Duration(hours: 22));
      guard.location('u', mysuru);
    });

    test('fake GPS is refused and flagged', () {
      expect(
        () => guard.location('u', bengaluru, mocked: true),
        refused('location_mocked'),
      );
      expect(guard.flagged['u'], contains('mock_location'));
      expect(guard.lastLocation('u'), isNull);
    });

    test('another city once a week; hopping around is refused', () {
      guard.location('u', bengaluru);
      now = now.add(const Duration(hours: 25));
      guard.location('u', london); // a real trip
      now = now.add(const Duration(hours: 25));
      expect(
        () => guard.location('u', bengaluru),
        throwsA(
          isA<GuardrailViolation>()
              .having((e) => e.code, 'code', 'location_implausible')
              .having((e) => e.retryAt, 'retryAt', isNotNull),
        ),
      );
      expect(guard.flagged['u'], contains('location_hopping'));
      now = now.add(const Duration(days: 6));
      guard.location('u', bengaluru);
    });

    test('faster than a plane is refused', () {
      final strict = Guardrails(
        clock: () => now,
        limits: const GuardrailLimits(locationCooldown: Duration(hours: 1)),
      )..location('u', bengaluru);
      now = now.add(const Duration(hours: 2));
      expect(
        () => strict.location('u', london),
        refused('location_implausible'),
      );
      expect(strict.flagged['u'], contains('impossible_travel'));
    });

    test('moving around town is fine every day', () {
      guard.location('u', bengaluru);
      for (var i = 1; i <= 3; i++) {
        now = now.add(const Duration(days: 1));
        guard.location('u', GeoPoint(12.97 + i * 0.05, 77.59));
      }
    });

    test('invalid points are refused', () {
      expect(
        () => guard.location('u', const GeoPoint(120, 0)),
        refused('validation_failed'),
      );
    });

    test('the nearest known city names the place', () {
      expect(nearestCity(bengaluru), 'Bengaluru');
      expect(nearestCity(london), 'London');
      expect(bengaluru.distanceKmTo(mysuru), closeTo(128, 5));
    });
  });

  test('three different reporters restrict someone', () {
    guard
      ..report('a', 'x')
      ..report('a', 'x')
      ..report('b', 'x')
      ..report('x', 'x');
    expect(guard.isRestricted('x'), isFalse);
    guard.report('c', 'x');
    expect(guard.isRestricted('x'), isTrue);
    expect(guard.flagged['x'], contains('reported'));
  });

  group('scam signals', () {
    test('money, links and moving off the app', () {
      expect(scamSignals('Can you send money by UPI?'), {ScamSignal.money});
      expect(scamSignals('add me on WhatsApp'), {ScamSignal.offPlatform});
      expect(scamSignals('call me +91 98765 43210'), {ScamSignal.offPlatform});
      expect(scamSignals('see bit.ly/abc'), {ScamSignal.link});
      expect(
        scamSignals('Nandi Hills at sunrise. You should come next time.'),
        isEmpty,
      );
      expect(
        scamWarning({ScamSignal.link, ScamSignal.money}),
        contains('money'),
      );
      expect(scamWarning({}), isNull);
    });
  });
}
