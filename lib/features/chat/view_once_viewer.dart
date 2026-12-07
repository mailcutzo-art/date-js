import 'dart:async';

import 'package:flutter/material.dart';

import '../../design_system/design_system.dart';
import '../../domain/models/message.dart';
import '../../shared/widgets/photo_art.dart';

/// Shows a view-once photo or video full screen, the one time it can be seen. A photo stays
/// until closed; a video plays once and closes itself. Screenshots and screen recording are
/// blocked app-wide (see `docs/security.md`), and nothing is kept once this closes.
Future<void> showViewOnce(BuildContext context, OpenedMedia media) =>
    Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: true,
        fullscreenDialog: true,
        pageBuilder: (_, _, _) => ViewOnceViewer(media: media),
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );

class ViewOnceViewer extends StatefulWidget {
  const ViewOnceViewer({required this.media, super.key});

  final OpenedMedia media;

  @override
  State<ViewOnceViewer> createState() => _ViewOnceViewerState();
}

class _ViewOnceViewerState extends State<ViewOnceViewer> {
  Timer? _ticker;
  double _played = 0;

  bool get _video => widget.media.kind == MessageKind.video;

  @override
  void initState() {
    super.initState();
    if (_video) {
      final total = (widget.media.videoSeconds ?? 1).clamp(1, 60) * 1000;
      _ticker = Timer.periodic(const Duration(milliseconds: 100), (t) {
        setState(() => _played = (t.tick * 100 / total).clamp(0.0, 1.0));
        if (_played >= 1) _close();
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _close() {
    _ticker?.cancel();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = widget.media.videoSeconds ?? 0;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            label: _video ? 'View-once video' : 'View-once photo',
            image: true,
            child: PhotoArt(seed: widget.media.seed),
          ),
          if (_video)
            Center(
              child: ExcludeSemantics(
                child: MeltText(
                  '0:${(seconds * (1 - _played)).ceil().toString().padLeft(2, '0')}',
                  variant: MeltTextVariant.h2,
                  color: Colors.white,
                ),
              ),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
              child: Column(
                children: [
                  if (_video)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, right: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(2),
                        child: LinearProgressIndicator(
                          value: _played,
                          minHeight: 3,
                          color: Colors.white,
                          backgroundColor: Colors.white24,
                          semanticsLabel: 'Video progress',
                        ),
                      ),
                    ),
                  Row(
                    children: [
                      const MeltIcon(
                        MeltIcons.eyeOff,
                        size: MeltIconSize.md,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MeltText(
                          _video
                              ? 'View once · plays one time'
                              : 'View once · gone when you close it',
                          variant: MeltTextVariant.small,
                          color: Colors.white,
                        ),
                      ),
                      CircleIconButton(
                        icon: MeltIcons.close,
                        semanticLabel: 'Close',
                        tone: CircleButtonTone.soft,
                        onPressed: _close,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// What the user picked in the attach sheet.
typedef AttachChoice = ({MessageKind kind, bool viewOnce});

/// Photo or video, and whether it is view once (on by default).
Future<AttachChoice?> showAttachSheet(BuildContext context) {
  var viewOnce = true;
  return showMeltBottomSheet<AttachChoice>(
    context,
    builder: (sheet) => StatefulBuilder(
      builder: (sheet, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SheetHeader(
            children: [
              SheetTitle('Send a photo or video'),
              SheetDescription(
                'View once: they can open it one time, then it\'s gone for both '
                'of you. Screenshots are blocked.',
              ),
            ],
          ),
          const SizedBox(height: MeltSpace.lg),
          MergeSemantics(
            child: Row(
              children: [
                const MeltIcon(MeltIcons.eyeOff, size: MeltIconSize.base),
                const SizedBox(width: MeltSpace.s10),
                const Expanded(
                  child: MeltText('View once', variant: MeltTextVariant.large),
                ),
                MeltSwitch(
                  value: viewOnce,
                  semanticLabel: 'View once',
                  onChanged: (v) => setState(() => viewOnce = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: MeltSpace.lg),
          MeltButton(
            label: 'Photo',
            leadingIcon: MeltIcons.image,
            variant: MeltButtonVariant.secondary,
            expand: true,
            onPressed: () =>
                Navigator.of(sheet)
                    .pop((kind: MessageKind.image, viewOnce: viewOnce)),
          ),
          const SizedBox(height: MeltSpace.sm),
          MeltButton(
            label: 'Video',
            leadingIcon: MeltIcons.video,
            variant: MeltButtonVariant.secondary,
            expand: true,
            onPressed: () =>
                Navigator.of(sheet)
                    .pop((kind: MessageKind.video, viewOnce: viewOnce)),
          ),
        ],
      ),
    ),
  );
}
