import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';

/// Small tick shown next to the name of a selfie-verified profile (Denim: a trust signal, not a
/// romantic one). Its label makes it more than a colour.
class VerifiedBadge extends StatelessWidget {
  const VerifiedBadge({this.size = 18, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      label: 'Verified profile',
      child: Container(
        width: size,
        height: size,
        decoration: ShapeDecoration(
          color: colors.denim,
          shape: const MeltShapeBorder(MeltShape.organicPebble),
        ),
        alignment: Alignment.center,
        child: MeltIcon(
          MeltIcons.check,
          size: size * 0.62,
          color: colors.onDenim,
          strokeWidth: 2.4,
        ),
      ),
    );
  }
}
