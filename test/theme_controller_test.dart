import 'package:burner/ui/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('follows the system until the user picks a mode', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ThemeController();
    await c.load();
    expect(c.mode, ThemeMode.system);
  });

  test('remembers the chosen mode across launches', () async {
    SharedPreferences.setMockInitialValues({});
    await ThemeController().set(ThemeMode.light);
    final again = ThemeController();
    await again.load();
    expect(again.mode, ThemeMode.light);

    await again.set(ThemeMode.system);
    final third = ThemeController();
    await third.load();
    expect(third.mode, ThemeMode.system);
  });

  test('ignores an unknown stored value', () async {
    SharedPreferences.setMockInitialValues({'burner.theme': 'sepia'});
    final c = ThemeController();
    await c.load();
    expect(c.mode, ThemeMode.system);
  });
}
