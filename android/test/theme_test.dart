import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:windeck/theme/windeck_theme.dart';

void main() {
  tearDown(() => Wd.apply(Brightness.dark));

  test('dark and light palettes keep text readable on the page ground', () {
    Wd.apply(Brightness.dark);
    expect(Wd.bg.computeLuminance(), lessThan(0.1));
    expect(Wd.fg.computeLuminance(), greaterThan(0.5));

    Wd.apply(Brightness.light);
    expect(Wd.bg.computeLuminance(), greaterThan(0.8));
    expect(Wd.fg.computeLuminance(), lessThan(0.1));
  });

  test('named hues are brightness-aware, not fixed', () {
    Wd.apply(Brightness.dark);
    final darkAccent = Wd.accent;
    final darkRed = Wd.red;

    Wd.apply(Brightness.light);
    expect(Wd.accent, isNot(darkAccent),
        reason: 'light mode must use its own accent');
    expect(Wd.red, isNot(darkRed),
        reason: 'light mode darkens reds so they stay readable');
    expect(Wd.onAccent, const Color(0xFFFFFFFF));
  });

  test('themeFor builds a theme for the requested brightness', () {
    final dark = Wd.themeFor(Brightness.dark);
    expect(dark.brightness, Brightness.dark);
    expect(dark.scaffoldBackgroundColor, const Color(0xFF000000));

    final light = Wd.themeFor(Brightness.light);
    expect(light.brightness, Brightness.light);
    expect(light.scaffoldBackgroundColor, const Color(0xFFF2F4F9));
  });
}
