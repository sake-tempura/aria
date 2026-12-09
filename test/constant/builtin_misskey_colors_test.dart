import 'dart:ui';

import 'package:aria/constant/builtin_misskey_colors.g.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('includes Tempura pink themes', () {
    final pinkCandy = builtinMisskeyColors.firstWhere(
      (colors) => colors.id == 'pink-candy',
    );
    final nightPink = builtinMisskeyColors.firstWhere(
      (colors) => colors.id == 'night-pink',
    );

    expect(pinkCandy.name, 'Pink Candy');
    expect(pinkCandy.isDark, isFalse);
    expect(pinkCandy.accent, const Color(0xffffaab0));
    expect(pinkCandy.bg, const Color(0xfffff5f8));
    expect(pinkCandy.error, const Color(0xffd9627b));

    expect(nightPink.name, 'Night Pink');
    expect(nightPink.isDark, isTrue);
    expect(nightPink.accent, const Color(0xffe5959a));
    expect(nightPink.bg, const Color(0xff161719));
    expect(nightPink.buttonGradateB, const Color(0xffada5e5));
  });
}
