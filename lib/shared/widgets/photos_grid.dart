import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../design_system/design_system.dart';
import 'photo_art.dart';

/// 3 x 2 grid of photo slots: filled slots show the photo with a remove button (the first is
/// the "Cover"), empty slots are an add button. With [onReorder], long-press a photo and drag
/// it onto another slot to swap places; screen readers get "Move earlier", "Move later" and
/// "Make cover photo" actions instead.
class PhotosGrid extends StatelessWidget {
  const PhotosGrid({
    required this.seeds,
    required this.onAdd,
    required this.onRemove,
    this.onReorder,
    this.maxPhotos = 6,
    super.key,
  });

  final List<int> seeds;
  final int maxPhotos;
  final VoidCallback onAdd;
  final ValueChanged<int> onRemove;

  /// Moves the photo at `from` to position `to`.
  final void Function(int from, int to)? onReorder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = MeltSpace.s10;
        final width = (constraints.maxWidth - gap * 2) / 3;
        final size = Size(width, width / 0.72);
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (var i = 0; i < maxPhotos; i++)
              SizedBox.fromSize(
                size: size,
                child: i < seeds.length
                    ? _slot(i, size)
                    : _Empty(onTap: onAdd, highlight: i == seeds.length),
              ),
          ],
        );
      },
    );
  }

  Widget _slot(int i, Size size) {
    final tile = _Filled(
      seed: seeds[i],
      index: i,
      count: seeds.length,
      onRemove: () => onRemove(i),
      onReorder: onReorder,
    );
    final reorder = onReorder;
    if (reorder == null) return tile;
    return DragTarget<int>(
      onWillAcceptWithDetails: (d) => d.data != i,
      onAcceptWithDetails: (d) => reorder(d.data, i),
      builder: (context, candidates, _) => LongPressDraggable<int>(
        data: i,
        feedback: Opacity(
          opacity: 0.85,
          child: SizedBox.fromSize(
            size: size,
            child: ClipRRect(
              borderRadius: MeltRadius.lgAll,
              child: PhotoArt(seed: seeds[i]),
            ),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.3, child: tile),
        child: AnimatedScale(
          scale: candidates.isEmpty ? 1 : 0.94,
          duration: MeltMotion.of(context, MeltMotion.instant),
          child: tile,
        ),
      ),
    );
  }
}

class _Filled extends StatelessWidget {
  const _Filled({
    required this.seed,
    required this.index,
    required this.count,
    required this.onRemove,
    required this.onReorder,
  });

  final int seed;
  final int index;
  final int count;
  final VoidCallback onRemove;
  final void Function(int from, int to)? onReorder;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reorder = onReorder;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: index == 0 ? 'Cover photo' : 'Photo ${index + 1} of $count',
      customSemanticsActions: reorder == null
          ? null
          : {
              if (index > 0) ...{
                const CustomSemanticsAction(label: 'Make cover photo'): () =>
                    reorder(index, 0),
                const CustomSemanticsAction(label: 'Move earlier'): () =>
                    reorder(index, index - 1),
              },
              if (index < count - 1)
                const CustomSemanticsAction(label: 'Move later'): () =>
                    reorder(index, index + 1),
            },
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: MeltRadius.lgAll,
            child: PhotoArt(seed: seed),
          ),
          if (index == 0)
            const Positioned(
              left: MeltSpace.sm,
              bottom: MeltSpace.sm,
              child: MeltBadge(
                text: 'Cover',
                variant: MeltBadgeVariant.ink,
                small: true,
              ),
            ),
          Positioned(
            right: 0,
            top: 0,
            child: MeltPressable(
              semanticLabel: 'Remove photo ${index + 1}',
              onTap: onRemove,
              child: SizedBox.square(
                dimension: MeltSize.iconButton,
                child: Center(
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: colors.ink.withValues(alpha: 0.7),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: MeltIcon(
                      MeltIcons.close,
                      size: MeltIconSize.sm,
                      color: colors.inkForeground,
                      strokeWidth: 2.2,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onTap, required this.highlight});

  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Semantics(
      container: true,
      child: MeltPressable(
        semanticLabel: 'Add photo',
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: colors.muted,
            borderRadius: MeltRadius.lgAll,
            border: Border.all(
              color: highlight ? colors.primaryText : colors.border,
              width: highlight ? 2 : 1,
            ),
          ),
          alignment: Alignment.center,
          child: MeltIcon(
            MeltIcons.add,
            size: 26,
            color: highlight ? colors.primaryText : colors.mutedForeground,
          ),
        ),
      ),
    );
  }
}

/// [seeds] with the item at [from] moved to [to].
List<int> reorderSeeds(List<int> seeds, int from, int to) {
  final next = [...seeds];
  final item = next.removeAt(from);
  next.insert(to, item);
  return next;
}
