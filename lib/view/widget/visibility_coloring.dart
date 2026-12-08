import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../provider/general_settings_notifier_provider.dart';

bool shouldColorNoteVisibility({
  required NoteVisibility visibility,
  required bool localOnly,
  required bool dontShowOnLtl,
  required bool isChannelNote,
}) {
  return !isChannelNote &&
      (visibility != NoteVisibility.public || localOnly || dontShowOnLtl);
}

bool shouldColorNote(Note note) {
  return shouldColorNoteVisibility(
    visibility: note.visibility ?? NoteVisibility.public,
    localOnly: note.localOnly,
    dontShowOnLtl: note.dontShowOnLtl,
    isChannelNote: note.channelId != null,
  );
}

bool shouldColorNoteDraft(NoteDraft draft) {
  return shouldColorNoteVisibility(
    visibility: draft.visibility ?? NoteVisibility.public,
    localOnly: draft.localOnly ?? false,
    dontShowOnLtl: false,
    isChannelNote: draft.channelId != null,
  );
}

class const VisibilityColoringStack({
  super.key,
  required final NoteVisibility? visibility,
  required final bool localOnly,
  required final bool enabled,
  required final Widget child,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final useNoteVisibilityColoring = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => settings.useNoteVisibilityColoring,
      ),
    );
    if (!enabled || !useNoteVisibilityColoring) return child;
    return Stack(
      children: [
        child,
        PositionedDirectional(
          end: 0.0,
          top: 0.0,
          bottom: 0.0,
          child: VisibilityColoring(
            visibility: visibility,
            localOnly: localOnly,
          ),
        ),
      ],
    );
  }
}

class const VisibilityColoring({
  super.key,
  required final NoteVisibility? visibility,
  required final bool localOnly,
  final double width = 6.0,
}) extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (
      enabled,
      publicNonLtlColor,
      homeColor,
      followersColor,
      specifiedColor,
      localOnlyColor,
    ) = ref.watch(
      generalSettingsNotifierProvider.select(
        (settings) => (
          settings.useNoteVisibilityColoring,
          settings.noteVisibilityColorPublicNonLtl,
          settings.noteVisibilityColorHome,
          settings.noteVisibilityColorFollowers,
          settings.noteVisibilityColorSpecified,
          settings.noteVisibilityColorLocalOnly,
        ),
      ),
    );
    if (!enabled) return const SizedBox.shrink();

    final color = switch (visibility) {
      NoteVisibility.publicNonLtl => publicNonLtlColor,
      NoteVisibility.home => homeColor,
      NoteVisibility.followers => followersColor,
      NoteVisibility.specified => specifiedColor,
      _ => Colors.transparent,
    };
    if (!localOnly && color.a == 0.0) return const SizedBox.shrink();

    return IgnorePointer(
      child: SizedBox(
        width: width,
        height: double.infinity,
        child: localOnly
            ? CustomPaint(
                painter: _DiagonalStripesPainter(color: localOnlyColor),
              )
            : DecoratedBox(decoration: BoxDecoration(color: color)),
      ),
    );
  }
}

class const _DiagonalStripesPainter({required final Color color})
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const stripeWidth = 5.0;
    const gapWidth = 5.0;
    final paint = Paint()..color = color;
    final path = Path();
    for (
      var x = -size.height;
      x < size.width + size.height;
      x += stripeWidth + gapWidth
    ) {
      path
        ..moveTo(x, size.height)
        ..lineTo(x + stripeWidth, size.height)
        ..lineTo(x + stripeWidth + size.height, 0.0)
        ..lineTo(x + size.height, 0.0)
        ..close();
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_DiagonalStripesPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
