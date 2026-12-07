import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/models/desires.dart';
import '../../domain/models/preferences.dart';
import '../../domain/models/profile.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/profile_repository.dart';
import 'repository_providers.dart';

enum AuthStage { signedOut, onboarding, signedIn }

class SessionState {
  const SessionState({
    this.stage = AuthStage.signedOut,
    this.phone = '',
    this.me,
    this.premium = false,
  });

  final AuthStage stage;
  final String phone;
  final Profile? me;
  final bool premium;

  SessionState copyWith({
    AuthStage? stage,
    String? phone,
    Profile? me,
    bool? premium,
  }) {
    return SessionState(
      stage: stage ?? this.stage,
      phone: phone ?? this.phone,
      me: me ?? this.me,
      premium: premium ?? this.premium,
    );
  }
}

/// Who is signed in and how far along they are. The router redirects on [SessionState.stage].
/// Every call that talks to the backend can throw; screens show the error.
class SessionController extends Notifier<SessionState> {
  @override
  SessionState build() => const SessionState();

  /// Picks up the session saved on this device (splash screen).
  Future<void> restore() async {
    final auth = await ref.read(authRepositoryProvider).restore();
    if (auth != null) await _enter(auth);
  }

  Future<void> requestOtp(String phone) async {
    await ref.read(authRepositoryProvider).requestOtp(phone);
    state = state.copyWith(phone: phone);
  }

  /// True (and signed in, or on to profile setup) when [code] is accepted.
  Future<bool> verifyOtp(String code) async {
    final auth = await ref
        .read(authRepositoryProvider)
        .verifyOtp(state.phone, code);
    if (auth == null) return false;
    await _enter(auth);
    return true;
  }

  Future<void> continueWithGoogle() async =>
      _enter(await ref.read(authRepositoryProvider).signInWithGoogle());

  Future<void> _enter(AuthResult auth) async {
    final account = auth.onboarded
        ? await ref.read(profileRepositoryProvider).fetchMe()
        : null;
    if (account == null) {
      state = state.copyWith(stage: AuthStage.onboarding);
    } else {
      _signIn(account);
    }
  }

  void _signIn(Account account) {
    ref.read(preferencesProvider.notifier).set(account.preferences);
    state = state.copyWith(
      stage: AuthStage.signedIn,
      me: account.me,
      premium: account.premium,
    );
  }

  /// Saves setup: [desires] first (when the user added some), then the profile, which
  /// signs in. A failure leaves the user in setup with the draft intact.
  Future<void> completeOnboarding(
    Profile me,
    Preferences preferences, {
    DateTime? birthday,
    Desires? desires,
  }) async {
    if (desires != null) {
      await ref.read(desiresRepositoryProvider).saveMine(desires);
    }
    _signIn(
      await ref
          .read(profileRepositoryProvider)
          .saveMe(me, preferences, birthday: birthday),
    );
  }

  Future<void> updateMe(Profile me) async {
    final account = await ref
        .read(profileRepositoryProvider)
        .saveMe(me, ref.read(preferencesProvider));
    state = state.copyWith(me: account.me);
  }

  /// Applies new filters at once and saves them in the background.
  void updatePreferences(Preferences preferences) {
    ref.read(preferencesProvider.notifier).set(preferences);
    final me = state.me;
    if (me == null) return;
    // shortcut: a failed save is dropped (the deck already uses the new filters); retry once
    // filters show a saving state.
    unawaited(
      ref
          .read(profileRepositoryProvider)
          .saveMe(me, preferences)
          .then((_) {}, onError: (Object _) {}),
    );
  }

  /// Demo toggle: a real build flips this from the billing flow, never from the UI.
  void setPremium({required bool value}) =>
      state = state.copyWith(premium: value);

  Future<void> signOut() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
    } finally {
      state = const SessionState();
    }
  }

  Future<void> deleteAccount() async {
    await ref.read(profileRepositoryProvider).deleteAccount();
    await signOut();
  }
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(
  SessionController.new,
);

class PreferencesController extends Notifier<Preferences> {
  @override
  Preferences build() => const Preferences();

  void set(Preferences value) => state = value;
}

final preferencesProvider =
    NotifierProvider<PreferencesController, Preferences>(
      PreferencesController.new,
    );
