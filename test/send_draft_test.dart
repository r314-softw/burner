import 'package:burner/services/send_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a saved draft comes back for the same account only', () async {
    final draft = SendDraft('alice', debounce: Duration.zero);
    draft.save(const DraftData(
      text: 'hello',
      ttl: Duration(days: 1),
      burnAfterRead: true,
      filePaths: ['/home/a/photo.jpg'],
    ));
    await draft.flush();

    final back = await SendDraft('alice').load();
    expect(back?.text, 'hello');
    expect(back?.ttl, const Duration(days: 1));
    expect(back?.burnAfterRead, isTrue);
    expect(back?.filePaths, ['/home/a/photo.jpg']);
    expect(await SendDraft('bob').load(), isNull);
  });

  test('saves are debounced and the last one wins', () async {
    final draft = SendDraft('alice', debounce: const Duration(milliseconds: 20));
    draft.save(const DraftData(text: 'h'));
    draft.save(const DraftData(text: 'hello'));
    expect(await SendDraft('alice').load(), isNull);
    await Future<void>.delayed(const Duration(milliseconds: 60));
    expect((await SendDraft('alice').load())?.text, 'hello');
  });

  test('clearing or emptying removes the draft', () async {
    final draft = SendDraft('alice', debounce: Duration.zero);
    draft.save(const DraftData(text: 'x'));
    await draft.flush();
    draft.save(const DraftData());
    await draft.flush();
    expect(await draft.load(), isNull);

    draft.save(const DraftData(text: 'y'));
    await draft.flush();
    await draft.clear();
    expect(await draft.load(), isNull);
  });

  test('clearAll forgets every account on this device', () async {
    for (final uid in ['a', 'b']) {
      final d = SendDraft(uid, debounce: Duration.zero)..save(const DraftData(text: 't'));
      await d.flush();
    }
    await SendDraft.clearAll();
    expect(await SendDraft('a').load(), isNull);
    expect(await SendDraft('b').load(), isNull);
  });

  test('no account keeps no draft', () async {
    final draft = SendDraft(null, debounce: Duration.zero)..save(const DraftData(text: 't'));
    await draft.flush();
    expect(await draft.load(), isNull);
  });
}
