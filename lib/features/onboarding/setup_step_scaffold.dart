import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';

/// Shared layout of every setup step: one headline (headlineLarge) and one muted helper line
/// over the step's content, and a pinned bottom bar with the one primary button (plus Skip on
/// optional steps). The bar rides above the keyboard.
class SetupStepScaffold extends StatelessWidget {
  const SetupStepScaffold({
    required this.title,
    required this.child,
    this.subtitle,
    this.ctaLabel = 'Continue',
    this.ctaEnabled = true,
    this.loading = false,
    this.onCta,
    this.secondaryLabel,
    this.onSecondary,
    this.titleStyle = MeltTextVariant.headlineLarge,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget child;
  final String ctaLabel;
  final bool ctaEnabled;
  final bool loading;
  final VoidCallback? onCta;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  /// The consent screen uses the romantic serif instead.
  final MeltTextVariant titleStyle;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              MeltSpace.xl2,
              MeltSpace.xl2,
              MeltSpace.xl2,
              MeltSpace.lg,
            ),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: MeltSpace.columnMax,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Semantics(
                      header: true,
                      child: MeltText(title, variant: titleStyle),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: MeltSpace.sm),
                      MeltText(subtitle!, variant: MeltTextVariant.muted),
                    ],
                    const SizedBox(height: MeltSpace.xl2),
                    child,
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            MeltSpace.xl2,
            MeltSpace.sm,
            MeltSpace.xl2,
            MeltSpace.lg,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: MeltSpace.columnMax),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MeltButton(
                    label: ctaLabel,
                    size: MeltButtonSize.lg,
                    expand: true,
                    loading: loading,
                    onPressed: ctaEnabled ? onCta : null,
                  ),
                  if (secondaryLabel != null) ...[
                    const SizedBox(height: MeltSpace.xs),
                    MeltButton(
                      label: secondaryLabel,
                      variant: MeltButtonVariant.ghost,
                      expand: true,
                      onPressed: onSecondary,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
