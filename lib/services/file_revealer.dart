import 'file_revealer_io.dart'
    if (dart.library.js_interop) 'file_revealer_web.dart' as impl;
import 'saved_file.dart';

/// Opens the folder holding [file] in the system file manager: Files on
/// Android, the default file manager on Linux (with the file selected when
/// the file manager supports it). Returns false when it couldn't.
Future<bool> revealSavedFile(SavedFile file) => impl.reveal(file);
