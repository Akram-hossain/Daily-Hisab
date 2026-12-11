// Picks the database engine for the platform being compiled.
//
// A conditional export rather than an `if (kIsWeb)` in main: this way the
// web-only package is never even seen by the Android and iOS builds, so
// nothing about web support can break them.
export 'db_factory_native.dart'
    if (dart.library.js_interop) 'db_factory_web.dart';
