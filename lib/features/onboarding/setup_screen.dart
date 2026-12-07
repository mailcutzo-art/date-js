import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers/onboarding_providers.dart';
import '../../app/providers/session_providers.dart';
import '../../app/shell/root_shell.dart';
import '../../design_system/design_system.dart';
import '../../shared/widgets/step_progress_header.dart';
import 'steps/about_step.dart';
import 'steps/age_distance_step.dart';
import 'steps/birthday_step.dart';
import 'steps/desires_step.dart';
import 'steps/done_step.dart';
import 'steps/gender_step.dart';
import 'steps/interested_in_step.dart';
import 'steps/interests_step.dart';
import 'steps/location_step.dart';
import 'steps/looking_for_step.dart';
import 'steps/name_step.dart';
import 'steps/photos_step.dart';
import 'steps/verify_step.dart';
import '../../shared/brand/melt_drips.dart';

/// Thirteen-step profile setup in one screen ([SetupStep]). Steps slide horizontally and are not
/// swipeable; the system back button walks one step back before it leaves the screen. Setup
/// resumes at the first step still missing an answer (the draft is saved on the device).
class SetupScreen extends ConsumerStatefulWidget {
  const SetupScreen({this.now, super.key});

  /// Injectable clock (age checks), for tests.
  final DateTime Function()? now;

  static int get stepCount => SetupStep.values.length;

  @override
  ConsumerState<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends ConsumerState<SetupScreen> {
  DateTime get _today => (widget.now ?? DateTime.now)();

  late int _step = ref.read(onboardingProvider).firstMissing(_today).index;
  late final PageController _pages = PageController(initialPage: _step);
  bool _saving = false;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Future<void> _go(int step) async {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
    final duration = MeltMotion.of(context, MeltMotion.page);
    if (duration == Duration.zero) {
      _pages.jumpToPage(step); // reduced motion
      return;
    }
    await _pages.animateToPage(
      step,
      duration: duration,
      curve: MeltMotion.smooth,
    );
  }

  void _next() => _go(_step + 1);

  Future<void> _finish() async {
    if (_saving) return;
    setState(() => _saving = true);
    final draft = ref.read(onboardingProvider);
    final now = _today;
    try {
      await ref
          .read(sessionProvider.notifier)
          .completeOnboarding(
            draft.toProfile(now),
            draft.toPreferences(now),
            birthday: draft.birthday,
            desires: draft.toDesires(),
          );
      ref.read(onboardingProvider.notifier).reset();
    } on Object catch (error) {
      // The draft is kept, so tapping again retries.
      if (mounted) showOfflineToast(ref, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _page(SetupStep step) => switch (step) {
    SetupStep.name => NameStep(onNext: _next),
    SetupStep.birthday => BirthdayStep(onNext: _next, now: widget.now),
    SetupStep.gender => GenderStep(onNext: _next),
    SetupStep.interestedIn => InterestedInStep(onNext: _next),
    SetupStep.lookingFor => LookingForStep(onNext: _next),
    SetupStep.ageDistance => AgeDistanceStep(onNext: _next, now: widget.now),
    SetupStep.desires => DesiresStep(onNext: _next),
    SetupStep.interests => InterestsStep(onNext: _next),
    SetupStep.photos => PhotosStep(onNext: _next),
    SetupStep.about => AboutStep(onNext: _next),
    SetupStep.location => LocationStep(onNext: _next),
    SetupStep.verify => VerifyStep(onNext: _next),
    SetupStep.done => DoneStep(
      onFinish: _finish,
      saving: _saving,
      now: widget.now,
    ),
  };

  @override
  Widget build(BuildContext context) {
    final step = SetupStep.values[_step];
    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0) _go(_step - 1);
      },
      child: Scaffold(
        backgroundColor: context.colors.background,
        body: SafeArea(
          child: Column(
            children: [
              MeltedHeader(
                seed: 14,
                child: StepProgressHeader(
                  step: _step,
                  total: SetupScreen.stepCount,
                  optional: step.optional,
                  onBack: _step == 0 ? null : () => _go(_step - 1),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  physics: const NeverScrollableScrollPhysics(),
                  children: [for (final s in SetupStep.values) _page(s)],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
