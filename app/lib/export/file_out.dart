// How a finished file leaves the app, which is not the same question on a
// phone as in a browser.
//
// On Android and iOS the share sheet is the right answer: it reaches Drive,
// WhatsApp, email and Files without this app knowing anything about them.
// A browser has no share sheet — navigator.share exists on iPhone Safari
// but not on most desktops — so there the file is simply downloaded.
export 'file_out_native.dart'
    if (dart.library.js_interop) 'file_out_web.dart';
