# Daily Hisab

A fully offline expense and income manager for Android and iPhone, built
from the approved screen design in `../preview.html`.

Nothing in this app talks to the network. Every figure comes from a SQLite
file on the phone, and the only way data leaves is when the user taps
export and chooses an app from the system share sheet.

## Running it

The platform folders are not in this repository — generate them once, then
run:

```
flutter create --platforms=android,ios .
flutter pub get
flutter run
```

`flutter create` only adds the `android/` and `ios/` folders; it leaves
`lib/`, `test/` and `pubspec.yaml` alone.

## How it is laid out

| Path | What lives there |
| --- | --- |
| `lib/data/db.dart` | The SQLite schema (v1) and the seed categories |
| `lib/data/repo.dart` | Every read and write; the only thing the UI talks to |
| `lib/data/models.dart` | `Money`, `Txn`, `Category`, `Budget`, totals |
| `lib/theme/palette.dart` | Every colour, light and dark |
| `lib/l10n/strings.dart` | English and Bangla, plus Bangla numerals |
| `lib/ui/` | One file per screen, plus shared widgets |
| `lib/export/` | CSV export and `.hisab` backup / restore |

## Rules worth keeping

**Money is an integer of poisha.** `Money.minor` is the smallest unit.
Never store or add money as a double: `0.1 + 0.2 != 0.3`, and a budgeting
app cannot afford that error.

**Dates are local calendar days.** `occurred_on` is a `YYYY-MM-DD` string,
so an entry made at 11pm stays on that day no matter the device's time
zone. `occurred_at` is only there to order entries within a day.

**Deletes are soft.** `deleted_at` is set rather than the row removed,
which is what makes undo a one-line update.

**The schema only moves forward.** `_v1` in `db.dart` is frozen. Any change
is a numbered step in `_migrate`, or installed apps lose their data.

**Colour only means a budget state.** Jade is safe, amber is close, coral
is over, and the accent marks something you can tap. Nothing is coloured
for decoration.

## What is not built yet

- A PDF statement (the design has the row; the generator is not written).
- Auto backup to Google Drive — the one feature that would use the
  network, deliberately left until last.
- Recurring entries and bill reminders.
- Bundled Inter / Space Grotesk fonts: the app currently uses the system
  font, which is why type looks slightly different from the preview.
