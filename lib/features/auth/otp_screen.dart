import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers/session_providers.dart';
import '../../app/shell/root_shell.dart';
import '../../design_system/design_system.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../shared/widgets/otp_field.dart';
import '../../shared/brand/melt_drips.dart';

/// Six-digit code entry with a resend countdown. A wrong code shakes the boxes.
class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({this.resendAfter = 30, super.key});

  final int resendAfter;

  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen>
    with SingleTickerProviderStateMixin {
  final _otpKey = GlobalKey<State<OtpField>>();
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  Timer? _ticker;
  late int _left = widget.resendAfter;
  bool _verifying = false;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _shake.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _ticker?.cancel();
    setState(() => _left = widget.resendAfter);
    _ticker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _left = math.max(0, _left - 1));
      if (_left == 0) t.cancel();
    });
  }

  Future<void> _verify(String code) async {
    setState(() {
      _verifying = true;
      _error = false;
    });
    final bool ok;
    try {
      ok = await ref.read(sessionProvider.notifier).verifyOtp(code);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _verifying = false);
      showOfflineToast(ref, error);
      return;
    }
    if (!mounted) return;
    setState(() => _verifying = false);
    if (!ok) {
      setState(() => _error = true);
      MeltHapticsScope.of(context).play(MeltHaptic.warning);
      unawaited(_shake.forward(from: 0));
    }
    // On success the session moves to onboarding and the router takes over.
  }

  Future<void> _resend() async {
    try {
      await ref
          .read(sessionProvider.notifier)
          .requestOtp(ref.read(sessionProvider).phone);
    } on Object catch (error) {
      if (mounted) showOfflineToast(ref, error);
      return;
    }
    if (!mounted) return;
    _startCountdown();
    ref.read(toastControllerProvider).show('Code sent');
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final phone = ref.watch(sessionProvider).phone;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            MeltedHeader(
              seed: 2,
              child: SubpageHeader(
                title: 'Verify',
                onBack: context.pop,
                divider: false,
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const MeltText(
                      'Enter the code',
                      variant: MeltTextVariant.h1,
                    ),
                    const SizedBox(height: 8),
                    MeltText(
                      'We sent a 6-digit code to $phone.',
                      variant: MeltTextVariant.muted,
                    ),
                    const SizedBox(height: 28),
                    AnimatedBuilder(
                      animation: _shake,
                      builder: (context, child) => Transform.translate(
                        offset: Offset(
                          math.sin(_shake.value * math.pi * 6) *
                              10 *
                              (1 - _shake.value),
                          0,
                        ),
                        child: child,
                      ),
                      child: OtpField(
                        key: _otpKey,
                        hasError: _error,
                        onChanged: (_) {
                          if (_error) setState(() => _error = false);
                        },
                        onCompleted: _verify,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (_error)
                      MeltText(
                        'That code is not right. Try again.',
                        variant: MeltTextVariant.small,
                        color: colors.destructive,
                      ),
                    if (_verifying)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: MeltSpinner(),
                      ),
                    const SizedBox(height: 24),
                    Center(
                      child: _left > 0
                          ? MeltText(
                              'Resend code in ${_left}s',
                              variant: MeltTextVariant.muted,
                            )
                          : MeltButton(
                              label: 'Resend code',
                              variant: MeltButtonVariant.ghost,
                              onPressed: _resend,
                            ),
                    ),
                    const SizedBox(height: 32),
                    const MeltBadge(
                      text: 'Demo build: use code $kDemoOtp',
                      variant: MeltBadgeVariant.amber,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
