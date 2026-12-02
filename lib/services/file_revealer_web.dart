import 'saved_file.dart';

/// Browsers decide where downloads go; there is nothing to open.
Future<bool> reveal(SavedFile file) async => false;
