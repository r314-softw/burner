import 'dart:convert';
import 'dart:io';

import 'package:burner/l10n/app_localizations.dart';
import 'package:burner/nearby/nearby_controllers.dart';
import 'package:burner/services/drop_service.dart';
import 'package:burner/services/firebase_exception.dart';
import 'package:burner/ui/errors.dart';
import 'package:burner/ui/locale_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> arb(String locale) =>
    jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map<String, dynamic>;

Set<String> keys(Map<String, dynamic> m) =>
    m.keys.where((k) => !k.startsWith('@')).toSet();

final _placeholder = RegExp(r'\{(\w+)[},]');

void main() {
  test('ES and PT have exactly the English keys', () {
    final en = keys(arb('en'));
    expect(keys(arb('es')), en);
    expect(keys(arb('pt')), en);
  });

  test('translations keep every placeholder', () {
    final en = arb('en');
    for (final locale in ['es', 'pt']) {
      final other = arb(locale);
      for (final key in keys(en)) {
        final want = _placeholder.allMatches(en[key] as String).map((m) => m[1]).toSet();
        final got = _placeholder.allMatches(other[key] as String).map((m) => m[1]).toSet();
        expect(got, want, reason: '$locale:$key');
      }
    }
  });

  test('device languages resolve to a supported locale', () {
    const supported = AppLocalizations.supportedLocales;
    expect(LocaleController.resolve([const Locale('pt', 'BR')], supported), const Locale('pt'));
    expect(LocaleController.resolve([const Locale('es', 'MX')], supported), const Locale('es'));
    expect(LocaleController.resolve([const Locale('de'), const Locale('es')], supported),
        const Locale('es'));
    expect(LocaleController.resolve([const Locale('ja')], supported), const Locale('en'));
  });

  test('errors are described in the chosen language', () async {
    final es = await AppLocalizations.delegate.load(const Locale('es'));
    final pt = await AppLocalizations.delegate.load(const Locale('pt'));
    const wrong = FirebaseRestException('INVALID_LOGIN_CREDENTIALS', 'x');
    expect(describeError(wrong, es), 'Correo o contraseña incorrectos.');
    expect(describeError(wrong, pt), 'E-mail ou senha incorretos.');
    expect(describeError(wrong), 'Wrong email or password.');

    const tooMany = DropValidationException(DropProblem.tooManyFiles, 'x');
    expect(describeError(tooMany, pt), 'Arquivos demais (máx. 20 por envio).');
    expect(describeError(const NearbyNotice.noAnswer('Ana Pixel'), es),
        'Ana Pixel no respondió. La solicitud caducó.');
  });

  test('plurals', () async {
    final pt = await AppLocalizations.delegate.load(const Locale('pt'));
    expect(pt.fileCount(1), '1 arquivo');
    expect(pt.fileCount(3), '3 arquivos');
    expect(durationLabel(pt, const Duration(days: 7)), '7 dias');
    final es = await AppLocalizations.delegate.load(const Locale('es'));
    expect(durationLabel(es, const Duration(hours: 1)), '1 hora');
  });
}
