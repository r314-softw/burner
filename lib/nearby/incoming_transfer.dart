import 'dart:typed_data';

import '../models/drop.dart';
import '../services/drop_service.dart';
import '../services/saved_file.dart';

/// Writes a downloaded file somewhere and says where it went.
typedef FileSink = Future<SavedFile?> Function(
  String name,
  Uint8List bytes,
  String mimeType,
);

/// What arrived from a nearby sender, already on disk.
class ReceivedTransfer {
  const ReceivedTransfer({
    required this.from,
    required this.files,
    required this.text,
    required this.failed,
  });

  /// The sender's device name.
  final String from;

  /// Files saved, in drop order.
  final List<SavedFile> files;

  /// Text that came with the drop (may be empty).
  final String text;

  /// Files that could not be downloaded or saved.
  final int failed;

  bool get hasText => text.isNotEmpty;

  /// A saved file whose folder can be opened.
  SavedFile? get revealable {
    for (final f in files.reversed) {
      if (f.canReveal) return f;
    }
    return null;
  }
}

/// Opens a delivered drop and saves everything right away, so receiving from
/// a nearby device needs no taps: the sender hands over a code, and this does
/// what the Receive page would do for "Download all".
class IncomingTransfer {
  const IncomingTransfer({required this.drops, required this.save});

  final DropService drops;
  final FileSink save;

  /// Null when the drop can't be found (expired, already opened).
  Future<ReceivedTransfer?> receive(String code, {required String from}) async {
    final Drop? drop = await drops.find(code);
    if (drop == null) return null;
    await drops.markReceived(drop);
    final saved = <SavedFile>[];
    var failed = 0;
    for (final file in drop.files) {
      try {
        final bytes = await drops.download(file);
        final where = await save(file.name, bytes, file.contentType);
        if (where != null) saved.add(where);
      } catch (_) {
        failed++;
      }
    }
    return ReceivedTransfer(
      from: from,
      files: saved,
      text: drop.text,
      failed: failed,
    );
  }
}
