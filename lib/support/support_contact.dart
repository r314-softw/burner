import 'package:url_launcher/url_launcher.dart';

import 'support_service.dart';

/// Where tickets are sent, from `config/plans.env.json`
/// (`PETECA_SUPPORT_EMAIL`, `PETECA_SUPPORT_TELEGRAM`). Empty hides that option.
///
/// Peteca has no backend, so it can't email you or message you on Telegram
/// itself (that would need secrets inside the app). Instead the ticket is
/// saved in Firestore and the user's own email app or Telegram opens with
/// the ticket already written; they tap Send.
class SupportContact {
  const SupportContact({required this.email, required this.telegram});

  static const fromEnvironment = SupportContact(
    email: String.fromEnvironment('PETECA_SUPPORT_EMAIL'),
    telegram: String.fromEnvironment('PETECA_SUPPORT_TELEGRAM'),
  );

  final String email;

  /// Telegram username, with or without `@`.
  final String telegram;

  bool get hasEmail => email.trim().isNotEmpty;
  bool get hasTelegram => telegram.trim().isNotEmpty;

  String _text(Ticket t, String from) =>
      '${t.subject}\n\n${t.message}\n\n— Ticket #${t.reference} · ${t.category.name} · $from';

  Uri emailUri(Ticket t, {required String from}) => Uri(
        scheme: 'mailto',
        path: email.trim(),
        query: _encode({
          'subject': '[Peteca #${t.reference}] ${t.subject}',
          'body': _text(t, from),
        }),
      );

  Uri telegramUri(Ticket t, {required String from}) => Uri.https(
        't.me',
        '/${telegram.trim().replaceFirst('@', '')}',
        {'text': _text(t, from)},
      );

  // mailto wants %20, not '+', for spaces.
  static String _encode(Map<String, String> params) => params.entries
      .map((e) => '${e.key}=${Uri.encodeComponent(e.value)}')
      .join('&');

  static Future<bool> open(Uri uri) =>
      launchUrl(uri, mode: LaunchMode.externalApplication);
}
