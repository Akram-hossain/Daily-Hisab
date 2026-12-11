import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Hands the bytes to the system share sheet.
Future<void> saveFile({
  required Uint8List bytes,
  required String name,
  required String mimeType,
}) async {
  await SharePlus.instance.share(
    ShareParams(
      files: [XFile.fromData(bytes, mimeType: mimeType, name: name)],
      // XFile's own name is ignored on most platforms; this is what the
      // share sheet actually shows and saves.
      fileNameOverrides: [name],
      subject: name,
    ),
  );
}
