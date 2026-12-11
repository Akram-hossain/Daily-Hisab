# Daily Hisab · দৈনিক হিসাব

A fully offline daily expense and income manager for Android and iPhone,
in English and Bangla.

Every figure lives in a SQLite file on the phone. Nothing is sent anywhere:
data leaves only when you tap export and pick an app from the system share
sheet, the same way WhatsApp hands a file to Drive or email.

| | |
| --- | --- |
| `preview.html` | The approved design — open it in a browser. Eight screens, light and dark, English and বাংলা. |
| `PLAN.md` | The build plan, with the database schema and the decisions behind it. |
| `app/` | The Flutter app. See [app/README.md](app/README.md). |
| `tool/assemble.sh` | Generates the Android and iOS shell and copies `app/` over it. |

## Builds

Push to `master` and GitHub Actions analyzes the code, runs the tests and
produces an **Android APK** you can download from the run's Artifacts and
install on your phone.

The **iOS** job is manual — run it from the Actions tab — for two reasons:
macOS runners bill at ten times the Linux rate, and an unsigned iOS build
cannot be installed on a real iPhone anyway. It is a compile check until an
Apple Developer certificate is added to the repository secrets.

## Not built yet

A PDF statement, automatic backup to Drive, recurring entries, and the app
icon and display name (the build is still labelled `daily_hisab`).
