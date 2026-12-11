import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:web/web.dart' as web;

/// On the web SQLite is WebAssembly, with the database kept in IndexedDB.
/// Every query, migration and transaction in this app is unchanged by it:
/// the same SQL runs on the phone and in the browser.
///
/// SQLite runs in the page rather than in a shared worker. The worker is
/// the package's default and keeps long queries off the UI thread, but it
/// costs a dependency on SharedWorker, which iPhone Safari has only
/// supported recently and which is exactly where this app is meant to be
/// added to the home screen. This app's queries are a few rows of one
/// person's spending, so there is nothing long to keep off the thread.
void configureDatabaseFactory() {
  databaseFactory = databaseFactoryFfiWebNoWebWorker;
  _askToKeepStorage();
}

/// Browsers treat ordinary site storage as disposable: under pressure, or
/// after a stretch of not visiting, a browser may clear IndexedDB without
/// asking, and this app's entire ledger lives there. Asking for persistent
/// storage marks it as data the person would miss, which is the whole
/// difference between a ledger and a cache.
///
/// It is a request, not a guarantee — a browser may refuse it — so it does
/// not replace taking a backup, and nothing here waits on the answer.
void _askToKeepStorage() {
  try {
    // An older browser without the API, or a refusal, is fine: the app
    // works either way, it just keeps its data on the browser's terms.
    web.window.navigator.storage.persist();
  } catch (_) {
    // Nothing here is worth failing a launch over.
  }
}
