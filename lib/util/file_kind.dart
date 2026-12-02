/// What a file is, from its MIME type or name: picks the icon in the app and
/// the emoji in notifications (which can't show icons per line).
enum FileKind {
  image('🖼️'),
  video('🎬'),
  audio('🎵'),
  pdf('📕'),
  archive('🗜️'),
  text('📝'),
  installer('📦'),
  other('📄');

  const FileKind(this.emoji);

  final String emoji;

  static FileKind of(String name, String contentType) {
    final type = contentType.toLowerCase();
    final lower = name.toLowerCase();
    if (type.startsWith('image/')) return image;
    if (type.startsWith('video/')) return video;
    if (type.startsWith('audio/')) return audio;
    if (type == 'application/pdf' || lower.endsWith('.pdf')) return pdf;
    if (type.contains('zip') || type.contains('tar') || type.contains('gzip')) {
      return archive;
    }
    if (type.startsWith('text/') || type.contains('json')) return text;
    if (lower.endsWith('.apk') ||
        lower.endsWith('.deb') ||
        lower.endsWith('.exe')) {
      return installer;
    }
    return other;
  }
}
