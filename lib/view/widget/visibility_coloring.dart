import 'dart:math';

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
    return Stack(
      children: [
        child,
        if (enabled && useNoteVisibilityColoring)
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
    final diagonal = sqrt(size.width * size.width + size.height * size.height);
    canvas
      ..save()
      ..clipRect(Offset.zero & size)
      ..translate(size.width / 2.0, size.height / 2.0)
      ..rotate(pi / 4.0);
    for (var x = -diagonal; x < diagonal; x += stripeWidth + gapWidth) {
      canvas.drawRect(
        Rect.fromLTWH(x, -diagonal, stripeWidth, diagonal * 2.0),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DiagonalStripesPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
