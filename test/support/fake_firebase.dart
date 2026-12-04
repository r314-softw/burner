import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// In-memory stand-in for the Firebase REST endpoints the app uses, enough to
/// run multi-device flows in tests. It does NOT evaluate security rules.
///
/// - Auth: `accounts:signInWithPassword` / `signInWithIdp` sign in as the
///   client's account.
/// - Firestore: GET doc, DELETE doc, `:commit` (create / merge with mask /
///   increment + REQUEST_TIME transforms / delete), `:runQuery` (one EQUAL).
/// - Storage: upload (POST ?name=) and download (?alt=media).
class FakeFirebase {
  /// Firestore documents by path (`drops/ABC234`), as REST `fields` JSON.
  final docs = <String, Map<String, dynamic>>{};
  final objects = <String, List<int>>{};

  /// Accounts deleted through `accounts:delete`.
  final deletedAccounts = <String>[];

  /// Trial accounts given an email through `accounts:update`.
  final upgradedAccounts = <String>[];

  /// HTTP client acting as the account [uid] / [email].
  http.Client clientFor(String uid, String email) => MockClient((request) async {
        final url = request.url.toString();
        if (url.contains('accounts:signInWithPassword')) {
          return _json({
            'localId': uid,
            'email': email,
            'idToken': 'token-$uid',
            'refreshToken': 'refresh-$uid',
            'expiresIn': '3600',
          });
        }
        if (url.contains('accounts:signUp')) {
          // Without an email: an anonymous (trial) account.
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          return _json({
            'localId': uid,
            if (body['email'] != null) 'email': body['email'],
            'idToken': 'token-$uid',
            'refreshToken': 'refresh-$uid',
            'expiresIn': '3600',
          });
        }
        if (url.contains('accounts:update')) {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          upgradedAccounts.add(uid);
          return _json({
            'localId': uid,
            'email': body['email'],
            'idToken': 'token2-$uid',
            'refreshToken': 'refresh2-$uid',
            'expiresIn': '3600',
          });
        }
        if (url.contains('accounts:signInWithIdp')) {
          // Google: signs in as the client's account (an existing one).
          return _json({
            'localId': uid,
            'email': email,
            'idToken': 'token-$uid',
            'refreshToken': 'refresh-$uid',
            'expiresIn': '3600',
            'isNewUser': false,
          });
        }
        if (url.contains('accounts:delete')) {
          deletedAccounts.add(uid);
          return _json({});
        }
        if (request.url.host == 'firebasestorage.googleapis.com') return _storage(request);
        if (request.url.host == 'firestore.googleapis.com') return _firestore(request);
        return http.Response('{}', 404);
      });

  Map<String, dynamic>? field(String path) => docs[path];

  http.Response _storage(http.Request request) {
    final name = request.url.queryParameters['name'];
    if (request.method == 'POST' && name != null) {
      objects[name] = request.bodyBytes;
      return _json({'name': name});
    }
    final segments = request.url.pathSegments;
    final object = Uri.decodeComponent(segments.last);
    if (request.method == 'GET') {
      final bytes = objects[object];
      return bytes == null ? http.Response('{}', 404) : http.Response.bytes(bytes, 200);
    }
    if (request.method == 'DELETE') {
      objects.remove(object);
      return _json({});
    }
    return http.Response('{}', 400);
  }

  http.Response _firestore(http.Request request) {
    final path = request.url.path;
    const marker = '/documents';
    final rest = path.substring(path.indexOf(marker) + marker.length);
    if (rest == ':commit') return _commit(jsonDecode(request.body) as Map<String, dynamic>);
    if (rest == ':runQuery') return _query(jsonDecode(request.body) as Map<String, dynamic>);
    final docPath = rest.substring(1);
    if (request.method == 'GET') {
      final fields = docs[docPath];
      if (fields == null) {
        return http.Response('{"error":{"code":404,"status":"NOT_FOUND"}}', 404);
      }
      return _json({'name': 'projects/p/databases/(default)/documents/$docPath', 'fields': fields});
    }
    if (request.method == 'DELETE') {
      docs.remove(docPath);
      return _json({});
    }
    return http.Response('{}', 400);
  }

  String _pathOf(String name) => name.substring(name.indexOf('/documents/') + 11);

  http.Response _commit(Map<String, dynamic> body) {
    final writes = (body['writes'] as List).cast<Map<String, dynamic>>();
    // Validate preconditions first so a failed commit changes nothing.
    for (final w in writes) {
      final update = w['update'] as Map<String, dynamic>?;
      final exists = (w['currentDocument'] as Map?)?['exists'];
      if (update != null && exists != null) {
        final present = docs.containsKey(_pathOf(update['name'] as String));
        if (exists != present) {
          return http.Response(
            '{"error":{"code":${exists ? 404 : 409},"status":"${exists ? 'NOT_FOUND' : 'ALREADY_EXISTS'}"}}',
            exists ? 404 : 409,
          );
        }
      }
    }
    final now = DateTime.now().toUtc().toIso8601String();
    for (final w in writes) {
      if (w['delete'] != null) {
        docs.remove(_pathOf(w['delete'] as String));
        continue;
      }
      final update = w['update'] as Map<String, dynamic>;
      final p = _pathOf(update['name'] as String);
      final fields = Map<String, dynamic>.from(update['fields'] as Map? ?? {});
      final mask = (w['updateMask'] as Map?)?['fieldPaths'] as List?;
      final doc = mask == null ? <String, dynamic>{} : Map<String, dynamic>.from(docs[p] ?? {});
      if (mask == null) {
        doc.addAll(fields);
      } else {
        for (final f in mask) {
          doc[f as String] = fields[f];
        }
      }
      for (final t in (w['updateTransforms'] as List? ?? const []).cast<Map<String, dynamic>>()) {
        final f = t['fieldPath'] as String;
        if (t['setToServerValue'] != null) {
          doc[f] = {'timestampValue': now};
        } else if (t['increment'] != null) {
          final by = int.parse('${(t['increment'] as Map)['integerValue']}');
          final current = int.tryParse('${(doc[f] as Map?)?['integerValue'] ?? 0}') ?? 0;
          doc[f] = {'integerValue': '${current + by}'};
        }
      }
      docs[p] = doc;
    }
    return _json({'writeResults': []});
  }

  http.Response _query(Map<String, dynamic> body) {
    final q = body['structuredQuery'] as Map<String, dynamic>;
    final collection = ((q['from'] as List).first as Map)['collectionId'] as String;
    final filter = (q['where'] as Map)['fieldFilter'] as Map;
    final field = (filter['field'] as Map)['fieldPath'] as String;
    final value = jsonEncode(filter['value']);
    final rows = [
      for (final e in docs.entries)
        if (e.key.startsWith('$collection/') &&
            !e.key.substring(collection.length + 1).contains('/') &&
            jsonEncode(e.value[field]) == value)
          {
            'document': {
              'name': 'projects/p/databases/(default)/documents/${e.key}',
              'fields': e.value,
            },
          },
    ];
    return http.Response(jsonEncode(rows), 200);
  }

  static http.Response _json(Object body) => http.Response.bytes(
        utf8.encode(jsonEncode(body)),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
}
