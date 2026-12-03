import 'dart:math';

import '../services/auth_service.dart';
import '../services/firebase_exception.dart';
import '../services/firestore_client.dart';
import '../telemetry/telemetry.dart';

/// Limits shared with the `tickets` rule in `firestore.rules`.
class TicketLimits {
  const TicketLimits._();

  static const maxSubject = 120;
  static const maxMessage = 4000;
}

enum TicketCategory { bug, question, billing, other }

enum TicketStatus { open, answered, closed }

/// A support request: `tickets/{id}`. Users create them and read their own;
/// the owner answers by email/Telegram and can set `status` in the console.
class Ticket {
  const Ticket({
    required this.id,
    required this.category,
    required this.subject,
    required this.message,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final TicketCategory category;
  final String subject;
  final String message;
  final TicketStatus status;
  final DateTime createdAt;

  /// Short reference shown to the user and put in the email subject.
  String get reference => id.substring(0, 6).toUpperCase();

  factory Ticket.fromMap(String id, Map<String, dynamic> map) => Ticket(
        id: id,
        category: TicketCategory.values.asNameMap()[map['category']] ?? TicketCategory.other,
        subject: map['subject'] as String? ?? '',
        message: map['message'] as String? ?? '',
        status: TicketStatus.values.asNameMap()[map['status']] ?? TicketStatus.open,
        createdAt: map['createdAt'] as DateTime? ?? DateTime.now(),
      );
}

/// Thrown for a ticket the rules would refuse.
enum TicketProblem { emptySubject, emptyMessage, tooLong }

class TicketValidationException implements Exception {
  const TicketValidationException(this.problem);
  final TicketProblem problem;

  @override
  String toString() => 'TicketValidationException($problem)';
}

/// Creates and lists the signed-in user's support tickets.
class SupportService {
  SupportService({
    required this._auth,
    required this._firestore,
    required this._platform,
    required this._appVersion,
  });

  final AuthService _auth;
  final FirestoreClient _firestore;
  final String _platform;
  final Future<String> Function() _appVersion;

  static final _random = Random.secure();

  static String newId() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(20, (_) => chars[_random.nextInt(chars.length)]).join();
  }

  AuthUser get _user {
    final user = _auth.user;
    if (user == null) {
      throw const FirebaseRestException('NOT_SIGNED_IN', 'You are not signed in.');
    }
    return user;
  }

  Future<Ticket> create({
    required TicketCategory category,
    required String subject,
    required String message,
  }) async {
    final user = _user;
    final s = subject.trim(), m = message.trim();
    if (s.isEmpty) throw const TicketValidationException(TicketProblem.emptySubject);
    if (m.isEmpty) throw const TicketValidationException(TicketProblem.emptyMessage);
    if (s.length > TicketLimits.maxSubject || m.length > TicketLimits.maxMessage) {
      throw const TicketValidationException(TicketProblem.tooLong);
    }
    final id = newId();
    await _firestore.commit([
      FirestoreWrite.create(
        _firestore.documentName('tickets/$id'),
        {
          'uid': user.uid,
          'email': user.email,
          'category': category.name,
          'subject': s,
          'message': m,
          'platform': _platform,
          'appVersion': await _appVersion(),
          'status': TicketStatus.open.name,
        },
        serverTimestamps: const ['createdAt'],
      ),
    ]);
    Telemetry.instance.event('ticket_create', {'category': category.name});
    return Ticket(
      id: id,
      category: category,
      subject: s,
      message: m,
      status: TicketStatus.open,
      createdAt: DateTime.now(),
    );
  }

  /// The user's tickets, newest first.
  Future<List<Ticket>> mine() async {
    final docs = await _firestore.whereEqual('tickets', 'uid', _user.uid, limit: 50);
    return [for (final d in docs) Ticket.fromMap(d.id, d.data)]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }
}
