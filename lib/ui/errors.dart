import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;

import '../l10n/app_localizations.dart';
import '../nearby/nearby_controllers.dart';
import '../services/drop_service.dart';
import '../services/firebase_exception.dart';
import '../services/file_revealer.dart';
import '../services/saved_file.dart';
import '../support/support_service.dart';
import '../telemetry/telemetry.dart';
import '../util/format.dart';
import 'locale_controller.dart';
import 'theme.dart';

/// Turns any error thrown by the services (or a [NearbyNotice]) into a
/// sentence in the user's language. Without [l] it falls back to English.
String describeError(Object error, [AppLocalizations? l]) {
  if (l == null) return _english(error);
  if (error is NearbyNotice) {
    return switch (error.kind) {
      NearbyNoticeKind.senderCancelled => l.senderCancelled,
      NearbyNoticeKind.noAnswer => l.noAnswer(error.deviceName ?? l.theOtherDevice),
    };
  }
  if (error is TicketValidationException) {
    return switch (error.problem) {
      TicketProblem.emptySubject || TicketProblem.emptyMessage => l.errTicketEmpty,
      TicketProblem.tooLong => l.errTicketTooLong(TicketLimits.maxMessage),
    };
  }
  if (error is DropValidationException) {
    return switch (error.problem) {
      DropProblem.empty => l.errEmptyDrop,
      DropProblem.textTooLong => l.errTextTooLong(DropLimits.maxTextChars),
      DropProblem.tooManyFiles => l.errTooManyFiles(DropLimits.maxFiles),
      DropProblem.ttlTooLong => l.errTtlTooLong,
      DropProblem.dropTooLarge =>
        l.errDropTooLarge(DropLimits.maxDropBytes ~/ (1024 * 1024)),
      DropProblem.tierDropTooLarge =>
        l.errTierDropTooLarge((error.limitBytes ?? 0) ~/ (1024 * 1024)),
      DropProblem.dropmailNeedsPremium => l.errDropmailPremium,
      DropProblem.trialUsedUp => l.trialUsedUpTitle,
      DropProblem.trialNeedsAccount => l.errTrialNeedsAccount,
      DropProblem.tierQuotaExceeded =>
        l.errTierQuota((error.limitBytes ?? 0) ~/ (1024 * 1024)),
    };
  }
  if (error is FirebaseRestException) {
    switch (error.code) {
      case 'EMAIL_NOT_FOUND':
      case 'INVALID_PASSWORD':
      case 'INVALID_LOGIN_CREDENTIALS':
        return l.errWrongCredentials;
      case 'EMAIL_EXISTS':
        return l.errEmailExists;
      case 'INVALID_EMAIL':
        return l.errInvalidEmail;
      case 'OPERATION_NOT_ALLOWED':
        return l.errSignInDisabled;
      case 'TOO_MANY_ATTEMPTS_TRY_LATER':
        return l.errTooManyAttempts;
      case 'USER_DISABLED':
        return l.errUserDisabled;
      case 'PERMISSION_DENIED':
        return l.errPermissionDenied;
      case 'NOT_FOUND':
        return l.errNotFound;
      case 'NOT_SIGNED_IN':
        return l.errNotSignedIn;
      case 'GOOGLE_NO_ACCOUNT':
      case 'ADMIN_ONLY_OPERATION': // sign-ups closed in the Firebase console
        return l.errGoogleNoAccount;
      case 'GOOGLE_OTHER_ACCOUNT':
        return l.errGoogleOtherAccount;
    }
    if (error.code.startsWith('WEAK_PASSWORD')) return l.errWeakPassword;
    if (error.code.contains('RECAPTCHA')) return l.errBotCheck;
    _unexpected(error);
    return error.message;
  }
  if (isNetworkError(error)) return l.errNetwork;
  _unexpected(error);
  return '$error';
}

/// An error with no friendly message of its own is likely a bug (or a rule
/// that denies something it shouldn't): report it, without a stack (the
/// catch sites don't keep one), grouped by type and Firebase error code.
void _unexpected(Object error) => Telemetry.instance.error(
      error,
      null,
      where: error is FirebaseRestException ? 'firebase:${error.code}' : '${error.runtimeType}',
    );

/// No connection, DNS failure or similar: not a bug, never reported.
bool isNetworkError(Object error) {
  if (error is http.ClientException) return true;
  final text = '$error';
  return text.contains('SocketException') || text.contains('Failed host lookup');
}

String _english(Object error) {
  if (error is NearbyNotice) {
    return error.kind == NearbyNoticeKind.senderCancelled
        ? 'The sender cancelled.'
        : 'No answer from ${error.deviceName}. The request expired.';
  }
  if (error is FirebaseRestException) return error.friendly;
  if (error is DropValidationException) return error.message;
  if (isNetworkError(error)) return 'Network error. Check your connection and try again.';
  return '$error';
}

/// "2h 3m" / "Expired", localized.
String remainingLabel(AppLocalizations l, DateTime until) {
  final r = formatRemaining(until);
  return r == 'expired' ? l.expired : r;
}

/// "10 minutes" / "1 hora" / "7 dias".
String durationLabel(AppLocalizations l, Duration d) {
  if (d.inDays >= 1) return l.durationDays(d.inDays);
  if (d.inHours >= 1) return l.durationHours(d.inHours);
  return l.durationMinutes(d.inMinutes);
}

/// "Saved to /home/…/report.pdf" / "Downloaded report.pdf", localized.
String savedMessage(AppLocalizations l, SavedFile f) {
  if (f.path != null) return l.savedTo(f.path!);
  if (f.browserDownload) return l.downloadedFile(f.name);
  return l.savedFile(f.name);
}

/// Tells the user where a download went, with a button that opens that folder
/// in the file manager when the platform can.
void showSaved(BuildContext context, SavedFile file) {
  final l = context.l10n;
  showMessage(
    context,
    savedMessage(l, file),
    actionLabel: file.canReveal ? l.showInFolder : null,
    onAction: file.canReveal ? () => revealSavedFile(file) : null,
  );
}
