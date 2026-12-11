import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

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
}
