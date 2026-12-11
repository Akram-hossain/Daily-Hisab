import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

/// Downloads the bytes under [name].
///
/// This is deliberately not navigator.share: that is missing from every
/// desktop browser, and an export that throws on a laptop is worse than
/// one that lands in the downloads folder. On iPhone a downloaded file
/// goes to Files, where the usual share sheet is one tap away.
Future<void> saveFile({
  required Uint8List bytes,
  required String name,
  required String mimeType,
}) async {
  final blob = web.Blob(
    [bytes.toJS].toJS,
    web.BlobPropertyBag(type: mimeType),
  );
  final url = web.URL.createObjectURL(blob);
  final link = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = name;
  web.document.body!.appendChild(link);
  link.click();
  link.remove();
  web.URL.revokeObjectURL(url);
}
