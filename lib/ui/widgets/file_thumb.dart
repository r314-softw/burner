import 'dart:typed_data';

import 'package:cross_file/cross_file.dart';
import 'package:flutter/material.dart';

import '../../util/file_kind.dart';
import '../../services/drop_service.dart' show guessContentType;
import 'ui_kit.dart';

/// A chosen file's preview: the picture itself for images (small enough to
/// read), the type's icon otherwise.
class FileThumb extends StatefulWidget {
  const FileThumb({
    super.key,
    required this.file,
    required this.size,
    this.extent = 40,
  });

  final XFile file;

  /// File size in bytes, to skip previews of huge pictures.
  final int size;
  final double extent;

  /// Bigger pictures just show the icon (reading them costs memory).
  static const maxPreviewBytes = 25 * 1024 * 1024;

  @override
  State<FileThumb> createState() => _FileThumbState();
}

class _FileThumbState extends State<FileThumb> {
  late final String _type =
      widget.file.mimeType ?? guessContentType(widget.file.name);
  late final Future<Uint8List?> _bytes = _read();

  Future<Uint8List?> _read() async {
    if (FileKind.of(widget.file.name, _type) != FileKind.image) return null;
    if (widget.size <= 0 || widget.size > FileThumb.maxPreviewBytes) {
      return null;
    }
    try {
      return await widget.file.readAsBytes();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final extent = widget.extent;
    final icon = IconBadge(
      fileIcon(widget.file.name, _type),
      size: extent,
      tone: PillTone.neutral,
    );
    return FutureBuilder<Uint8List?>(
      future: _bytes,
      builder: (context, snap) {
        final bytes = snap.data;
        if (bytes == null) return icon;
        final dpr = MediaQuery.devicePixelRatioOf(context);
        return ClipRRect(
          borderRadius: BorderRadius.circular(extent * 0.32),
          child: Image.memory(
            bytes,
            width: extent,
            height: extent,
            fit: BoxFit.cover,
            // Decode at thumbnail size, not the photo's full resolution.
            cacheWidth: (extent * dpr).round(),
            gaplessPlayback: true,
            excludeFromSemantics: true,
            errorBuilder: (_, _, _) => icon, // HEIC, RAW…: no preview
          ),
        );
      },
    );
  }
}

/// "PDF", "JPG"…: a short type label from the file name.
String fileTypeLabel(String name) {
  final dot = name.lastIndexOf('.');
  if (dot <= 0 || dot == name.length - 1) return '';
  final ext = name.substring(dot + 1);
  return ext.length <= 5 ? ext.toUpperCase() : '';
}
