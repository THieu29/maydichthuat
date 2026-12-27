import 'dart:io';
import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';

Future<bool> exportBytesFile({
  required String filename,
  required Uint8List bytes,
  required String mimeType,
}) async {
  final ext = filename.contains('.') ? filename.split('.').last.toLowerCase() : '';
  final location = await getSaveLocation(
    suggestedName: filename,
    acceptedTypeGroups: [
      if (ext.isNotEmpty)
        XTypeGroup(
          label: ext.toUpperCase(),
          extensions: [ext],
          mimeTypes: [mimeType],
        ),
    ],
  );
  if (location == null) return false;
  await File(location.path).writeAsBytes(bytes, flush: true);
  return true;
}
