import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:misskey_dart/misskey_dart.dart';

import '../../extension/text_style_extension.dart';
import '../../model/account.dart';
import '../../provider/proxied_image_url_provider.dart';
import '../../util/safe_parse_color.dart';
import 'image_widget.dart';

const _rainbowColors = [
  Color(0xFFFF0000),
  Color(0xFFFF7F00),
  Color(0xFFFFFF00),
  Color(0xFF00FF00),
  Color(0xFF00FFFF),
  Color(0xFF0000FF),
  Color(0xFF8B00FF),
  Color(0xFFFF0000),
];

class const _RainbowBorderPainter({
  required final double rotation,
  required final double borderRadius,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..shader = SweepGradient(
        colors: _rainbowColors,
        transform: GradientRotation(rotation),
      ).createShader(rect);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(0.5), Radius.circular(borderRadius)),
      paint,
    );
  }

  @override
  bool shouldRepaint(_RainbowBorderPainter oldDelegate) {
    return oldDelegate.rotation != rotation ||
        oldDelegate.borderRadius != borderRadius;
  }
}

class const RoleChip({
  super.key,
  required final Account account,
  required final UserRole role,
  final void Function()? onTap,
}) extends HookConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final height = DefaultTextStyle.of(context).style.lineHeight;
    final isRainbow = role.isRainbow ?? false;
    final roleIconUrl = role.iconUrl;
    final proxiedIconUrl = roleIconUrl != null
        ? ref.watch(
            proxiedImageUrlProvider(account.host, roleIconUrl, preview: true),
          )
        : null;
    final animationController = useAnimationController(
      duration: const Duration(seconds: 5),
    );
    useEffect(() {
      if (isRainbow) {
        animationController.repeat();
      }
      return null;
    }, [isRainbow]);
    final rotation = useAnimation(animationController) * 2 * math.pi;
    final text = Text(role.name);

    return Tooltip(
      message: role.description ?? '',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(height),
        child: CustomPaint(
          painter: isRainbow
              ? _RainbowBorderPainter(rotation: rotation, borderRadius: height)
              : null,
          child: Container(
            decoration: isRainbow
                ? null
                : BoxDecoration(
                    border: Border.all(
                      color:
                          safeParseColor(role.color) ??
                          Theme.of(context).colorScheme.outlineVariant,
                    ),
                    borderRadius: BorderRadius.circular(height),
                  ),
            padding: const EdgeInsets.symmetric(vertical: 4.0, horizontal: 8.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (role case UserRole(:final iconUrl))
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 4.0),
                    child: ImageWidget(
                      url: (proxiedIconUrl ?? iconUrl).toString(),
                      height: height,
                    ),
                  ),
                if (isRainbow)
                  ShaderMask(
                    shaderCallback: (bounds) => LinearGradient(
                      colors: _rainbowColors,
                      transform: GradientRotation(rotation),
                    ).createShader(bounds),
                    child: text,
                  )
                else
                  text,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
