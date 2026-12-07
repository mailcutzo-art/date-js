import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';

/// The Wine, soft-blob Like button. Once [liked] it becomes a quiet "Liked" label (with a check,
/// so the state is not carried by colour alone) that cannot be pressed again.
class LikeButton extends StatelessWidget {
  const LikeButton({
    required this.name,
    required this.liked,
    required this.onPressed,
    this.size = MeltButtonSize.lg,
    super.key,
  });

  /// Whose card it is, for the screen-reader label ("Like Aria").
  final String name;
  final bool liked;
  final VoidCallback onPressed;
  final MeltButtonSize size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return AnimatedSwitcher(
      duration: MeltMotion.of(context, MeltMotion.morph),
      child: liked
          ? Semantics(
              key: const ValueKey('liked'),
              container: true,
              label: 'You liked $name',
              child: ExcludeSemantics(
                child: Container(
                  height: size.height,
                  padding: EdgeInsets.symmetric(
                    horizontal: size.horizontalPadding,
                  ),
                  decoration: ShapeDecoration(
                    color: colors.wine.withValues(alpha: 0.35),
                    shape: MeltShapeBorder(
                      MeltShape.softBlob,
                      side: BorderSide(color: colors.wineText),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      MeltIcon(
                        MeltIcons.check,
                        size: MeltIconSize.base,
                        color: colors.textPrimary,
                      ),
                      const SizedBox(width: MeltSpace.sm),
                      MeltText(
                        'Liked',
                        variant: MeltTextVariant.button,
                        color: colors.textPrimary,
                      ),
                    ],
                  ),
                ),
              ),
            )
          : MeltButton(
              key: const ValueKey('like'),
              label: 'Like',
              semanticLabel: 'Like $name',
              leadingIcon: MeltIcons.heart,
              variant: MeltButtonVariant.wine,
              shape: MeltShape.softBlob,
              size: size,
              onPressed: onPressed,
            ),
    );
  }
}
