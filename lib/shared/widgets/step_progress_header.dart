import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';

/// Top bar of the multi-step setup: back button (hidden on the first step), a progress bar and
/// an "Optional" tag on steps that can be skipped.
class StepProgressHeader extends StatelessWidget {
  const StepProgressHeader({
    required this.step,
    required this.total,
    this.onBack,
    this.optional = false,
    super.key,
  });

  /// Zero-based index of the current step.
  final int step;
  final int total;
  final VoidCallback? onBack;
  final bool optional;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        MeltSpace.sm,
        MeltSpace.sm,
        MeltSpace.xl,
        0,
      ),
      child: Row(
        children: [
          SizedBox(
            width: MeltSpace.xl5,
            height: MeltSpace.xl5,
            child: onBack == null
                ? null
                : CircleIconButton(
                    icon: MeltIcons.arrowLeft,
                    semanticLabel: 'Back',
                    tone: CircleButtonTone.soft,
                    diameter: 40,
                    onPressed: onBack,
                  ),
          ),
          const SizedBox(width: MeltSpace.sm),
          Expanded(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: (step + 1) / total),
              duration: MeltMotion.of(context, MeltMotion.progress * 1.5),
              curve: MeltMotion.fastOutSlowIn,
              builder: (context, value, _) => MeltProgressBar(
                progress: value,
                height: 6,
                semanticLabel: 'Step ${step + 1} of $total',
              ),
            ),
          ),
          if (optional) ...[
            const SizedBox(width: MeltSpace.md),
            const MeltBadge(
              text: 'Optional',
              variant: MeltBadgeVariant.muted,
              small: true,
            ),
          ],
        ],
      ),
    );
  }
}
