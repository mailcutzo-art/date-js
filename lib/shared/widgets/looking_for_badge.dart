import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../domain/models/looking_for.dart';

/// The small "Looking for" badge on cards and profiles.
class LookingForBadge extends StatelessWidget {
  const LookingForBadge({required this.value, super.key});

  final LookingFor value;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'Looking for: ${value.label}',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: MeltSpace.s10,
            vertical: MeltSpace.xs,
          ),
          decoration: ShapeDecoration(
            color: colors.cream,
            shape: const MeltShapeBorder(MeltShape.organicPill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              MeltIcon(
                MeltIcons.search,
                size: MeltIconSize.xs,
                color: colors.onLightAccent,
              ),
              const SizedBox(width: MeltSpace.xs),
              Flexible(
                child: Text(
                  value.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: MeltTypography.of(MeltTextVariant.caption)
                      .copyWith(color: colors.onLightAccent),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
