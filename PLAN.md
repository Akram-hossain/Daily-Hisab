# Daily Hisab — Offline Expense Manager: Build Plan

A mobile app for daily expense tracking, monthly budgets/targets, and weekly/monthly/yearly
reports. **Fully offline. No account, no server, no internet required.** Data lives in SQLite on
the device. Export and backup go out through the normal share sheet, exactly like WhatsApp chat
export — the app writes a file, the OS lets the user send it to Google Drive, WhatsApp, email, or
wherever they like.

---

## 1. Core product rules

These are the rules that keep it usable for a "random user":

1. **No signup, no onboarding wall.** First launch → straight to the home screen with default
   categories already there.
2. **Logging an expense takes ~3 seconds.** Open → big FAB → number pad is already focused →
   type amount → tap a category chip → Save. Date defaults to today. Note is optional.
3. **One number on top.** Home shows "spent today" and "spent this month vs. your target".
   Everything else is a tap away, not on screen.
4. **Nothing is ever lost silently.** Backup/restore ships in the first release, not later, and the
   app nags gently if no backup exists.
5. **Works with one hand, on a cheap phone, in bright sunlight.** Large tap targets, high contrast,
   no tiny text, no animation that blocks input.

---

## 2. Technology choice

**Recommended: Flutter (Dart).**

| Need | Flutter answer |
|---|---|
| Android + iOS from one codebase | Yes, one UI codebase |
| Local SQLite | `sqflite` (raw) or `drift` (typed, migrations, reactive queries) |
| Charts for reports | `fl_chart` |
| Share/export files | `share_plus` (opens native share sheet → Drive/WhatsApp/email) |
| Pick a backup file to restore | `file_picker` |
| PDF monthly report | `pdf` + `printing` |
| Settings storage | `shared_preferences` |
| App lock | `local_auth` (fingerprint/face) |
| Home-screen quick add | `home_widget` (later phase) |

Why Flutter over React Native here: the UI is a lot of custom lists, charts, and bottom sheets, and
Flutter renders those identically on both platforms with less native plumbing. SQLite support is
mature, and `drift` gives schema migrations plus queries that auto-refresh the UI when a row
changes — which is most of what this app does.

**If you prefer JavaScript**, the equivalent stack is React Native + Expo, `expo-sqlite`,
`victory-native` or `react-native-gifted-charts`, `expo-sharing`, `expo-document-picker`. Same plan,
same data model; only section 2 changes.

**State management:** Riverpod. **Architecture:** simple three layers — `data` (DB + DAOs), `domain`
(models + calculations), `ui` (screens + widgets). No over-engineering; this is a single-user local
app.

---

## 3. Data model (SQLite)

```sql
-- Money is stored as INTEGER in the smallest unit (paisa/cents). Never use floating point for money.

CREATE TABLE categories (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  name          TEXT    NOT NULL,
  icon          TEXT    NOT NULL,           -- icon key, e.g. 'food'
  color         INTEGER NOT NULL,           -- ARGB
  kind          TEXT    NOT NULL,           -- 'expense' | 'income'
  is_default    INTEGER NOT NULL DEFAULT 0,
  sort_order    INTEGER NOT NULL DEFAULT 0,
  archived_at   INTEGER                     -- soft delete; keeps old reports intact
);

CREATE TABLE accounts (                     -- cash, bank, card, bKash/Nagad...
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  name          TEXT    NOT NULL,
  icon          TEXT,
  opening_balance INTEGER NOT NULL DEFAULT 0,
  archived_at   INTEGER
);

CREATE TABLE transactions (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  amount_minor  INTEGER NOT NULL,           -- always positive
  kind          TEXT    NOT NULL,           -- 'expense' | 'income'
  category_id   INTEGER NOT NULL REFERENCES categories(id),
  account_id    INTEGER REFERENCES accounts(id),
  occurred_on   TEXT    NOT NULL,           -- 'YYYY-MM-DD' local date — makes date grouping trivial
  occurred_at   INTEGER NOT NULL,           -- epoch ms, for ordering within a day
  note          TEXT,
  created_at    INTEGER NOT NULL,
  updated_at    INTEGER NOT NULL,
  deleted_at    INTEGER                     -- soft delete, enables undo
);
CREATE INDEX idx_tx_date     ON transactions(occurred_on);
CREATE INDEX idx_tx_category ON transactions(category_id, occurred_on);

CREATE TABLE budgets (
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  category_id   INTEGER REFERENCES categories(id),  -- NULL = overall budget
  period        TEXT    NOT NULL,           -- 'monthly' | 'weekly'
  amount_minor  INTEGER NOT NULL,
  starts_on     TEXT    NOT NULL,           -- when this target took effect
  ends_on       TEXT,                        -- NULL = still active
  rollover      INTEGER NOT NULL DEFAULT 0  -- carry unspent amount to next period
);

CREATE TABLE recurring_rules (              -- Phase 3
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  amount_minor  INTEGER NOT NULL,
  kind          TEXT    NOT NULL,
  category_id   INTEGER NOT NULL,
  account_id    INTEGER,
  note          TEXT,
  frequency     TEXT    NOT NULL,           -- 'daily'|'weekly'|'monthly'|'yearly'
  interval_n    INTEGER NOT NULL DEFAULT 1,
  next_due_on   TEXT    NOT NULL,
  ends_on       TEXT,
  auto_add      INTEGER NOT NULL DEFAULT 0  -- 0 = just remind, 1 = insert automatically
);

CREATE TABLE attachments (                  -- Phase 3, receipt photos
  id            INTEGER PRIMARY KEY AUTOINCREMENT,
  transaction_id INTEGER NOT NULL REFERENCES transactions(id),
  file_path     TEXT    NOT NULL
);

CREATE TABLE app_meta (                     -- schema_version, currency, month_start_day, etc.
  key           TEXT PRIMARY KEY,
  value         TEXT NOT NULL
);
```

**Decisions worth noting:**

- **Integer minor units for money.** `12.50` is stored as `1250`. Floating point silently corrupts
  totals; this avoids it permanently.
- **`occurred_on` as a text date.** Reports group by day/week/month with plain SQL string
  functions, no timezone surprises. `occurred_at` only orders entries inside a day.
- **Soft deletes.** `deleted_at` gives a free "Undo" snackbar and protects historical reports.
- **Budgets are versioned, not overwritten.** Raising a target in March doesn't rewrite January's
  report. New target = new row, old row gets `ends_on`.
- **`month_start_day` in `app_meta`.** Many people budget from salary day, not the 1st. One setting,
  and every report respects it.
- **Schema version from day one** with numbered migrations — restoring an old backup into a newer
  app must work.

**Seed data** on first run: Food, Transport, Groceries, Bills, Rent, Health, Shopping, Education,
Family, Mobile/Internet, Eating out, Other (expense); Salary, Business, Gift, Other (income).
Accounts: Cash, Bank, Mobile wallet.

---

## 4. Screens

**1. Home (Today)**
- Spent today, big.
- Month ring: spent / target, with "₹X left, Y days to go" and a projection ("at this rate you'll
  finish ~8% over").
- Last 5 entries, swipe to delete with undo.
- Floating "+" button.

**2. Add / Edit entry (bottom sheet)**
- Amount with a custom large keypad (not the system keyboard), expense/income toggle.
- Category as a scrollable chip grid, most-used first.
- Date chip (Today / Yesterday / pick), account chip, optional note.
- Save and Save-and-add-another.

**3. Transactions**
- Grouped by day with daily subtotals, sticky month header.
- Filter sheet: date range, category, account, amount range; text search in notes.
- Month total at top; swipe between months.

**4. Reports**
- Tabs: **Weekly / Monthly / Yearly**.
- Donut by category with a tappable legend (tap → that category's entries for the period).
- Bar trend: daily bars for a month, monthly bars for a year.
- "vs. last period" delta, biggest category, biggest single expense, daily average.
- Export button → CSV or PDF for the shown period.

**5. Budget / Targets**
- One overall monthly target, plus optional per-category targets.
- Progress bars, green/amber/red; a line for "safe to spend per day for the rest of the month".
- Optional weekly target.

**6. Settings**
- Currency and symbol, month start day, first day of week, theme (light/dark/system), language.
- Categories and accounts management (add, rename, reorder, archive).
- **Backup & export** (its own section, see below).
- App lock with biometric.

---

## 5. Export, backup, and restore

This is the part that decides whether people trust the app. Three separate features — don't merge
them:

**a. Report export (sharing data with others)**
- CSV: one row per transaction, with headers — opens in Excel/Sheets.
- PDF: a formatted monthly/yearly statement with the charts and category table.
- Flow: generate file into the app's cache directory → `share_plus` → the native share sheet →
  user picks Google Drive, WhatsApp, Gmail, anything. **No Google API keys, no OAuth, no internet
  permission needed from us.** This is exactly the WhatsApp "Export chat" mechanism.

**b. Full backup (protecting the user's own data)**
- A single `.hisab` file: a zip containing a JSON dump of every table plus a `manifest.json`
  (schema version, app version, row counts, timestamp, checksum). Prefer this over shipping the raw
  `.db` file — it survives schema changes and is inspectable.
- Save via the system file picker (so it can land in Drive's local folder) or send via share sheet.
- Settings shows **"Last backup: 12 days ago"** in amber past 7 days.

**c. Restore**
- Pick file → validate manifest and checksum → show a summary ("1,284 entries, 14 categories,
  up to 10 Dec 2026") → require an explicit confirm → run forward migrations → **replace**
  existing data, after automatically snapshotting the current DB so a bad restore is recoverable.
- Merge-restore is a trap for v1. One clear "replace everything" path, well tested.

**d. Later, optional: hands-off Google Drive auto-backup**
- This is the only feature that needs internet and OAuth (`google_sign_in` + `googleapis`, Drive
  `appDataFolder` scope), so it belongs in Phase 4 and must stay strictly optional, with the app
  fully usable if it's never enabled. WhatsApp-style scheduled daily backup lives here.

**Android note:** target scoped storage properly — use the Storage Access Framework via
`file_picker`'s save dialog and the share sheet. Do not write to arbitrary public paths, and never
request `MANAGE_EXTERNAL_STORAGE`; it will get the app rejected from Play.

---

## 6. Build phases

**Phase 0 — Foundation (2–3 days)**
Flutter project, folder structure, theme and typography, Riverpod wiring, `drift` schema v1 with
migration runner, seed data, DB unit tests.

**Phase 1 — MVP, usable daily (1.5–2 weeks)**
Add/edit/delete with undo, category management, Home screen, Transactions list grouped by day,
single overall monthly target with progress, CSV export via share sheet, full backup + restore.
→ At the end of this phase the app is genuinely usable and your data is safe. Start using it
yourself here; it will tell you more than any spec.

**Phase 2 — Reports and budgets (1.5 weeks)**
Weekly/monthly/yearly report tabs, donut + bar charts, period comparison, per-category budgets,
filters and search, PDF statement, month-start-day setting.

**Phase 3 — Depth (2 weeks)**
Income and running balance, multiple accounts, recurring entries with reminders, receipt photos,
biometric app lock, dark theme polish, home-screen quick-add widget.

**Phase 4 — Release (1 week)**
Onboarding (3 screens, skippable), empty states, localization (English + Bangla), accessibility
pass, Play Store listing and privacy policy ("all data stays on your device"), optional Drive
auto-backup, then iOS/App Store.

---

## 7. Things that will bite, and the answer

| Risk | Handling |
|---|---|
| Users lose data on phone change | Backup/restore in Phase 1, visible reminder, restore tested against old schema versions |
| Floating-point money errors | Integer minor units everywhere; a lint rule banning `double` for money |
| Schema change breaks old backups | Numbered migrations from v1, plus a restore test fixture per schema version |
| Report math drifts from the list view | One shared query layer; tests asserting report totals equal the sum of listed rows |
| Timezone/DST shifting entries by a day | Store local `YYYY-MM-DD`; never derive the report date from a UTC timestamp |
| Slow on low-end phones with 10k+ rows | Indexed queries, paginated list, aggregates computed in SQL not Dart |
| Feature creep killing simplicity | Home screen is capped at one primary number and one list — permanently |

---

## 8. Suggested folder structure

```
lib/
  main.dart
  app/            theme, router, localization
  data/
    db/           drift database, tables, migrations
    dao/          transactions_dao, budgets_dao, reports_dao
    backup/       export_csv, export_pdf, backup_file, restore
  domain/
    models/       Transaction, Category, Budget, Period
    period/       month/week/year boundary logic (month_start_day aware)
    reports/      aggregation + comparison calculations
  ui/
    home/  add_entry/  transactions/  reports/  budget/  settings/
    widgets/      amount_keypad, category_chip, progress_ring, charts
test/
  domain/         period + report math (the highest-value tests)
  data/           migrations, backup round-trip
```

---

## 9. Where the build stands

The design was approved from `preview.html` (eight screens, light and dark,
English and বাংলা) and Phase 1 is written in `app/`. See `app/README.md`
for how to run it and the rules worth keeping.

Built:

- Schema v1 and the seed categories — `app/lib/data/db.dart`
- Every read and write the UI needs — `app/lib/data/repo.dart`
- Today, Add entry (expense and income), Ledger, Insight, Limits, Settings
- English and Bangla with Bangla numerals, and light / dark / system
- CSV export and `.hisab` backup and restore through the share sheet

Not built yet:

- PDF statement, auto backup to Drive, recurring entries and reminders
- Bundled Inter / Space Grotesk fonts (the app uses the system font today)

Next:

1. Run it on a phone and log a week of real spending yourself — your own
   friction list beats guesswork.
2. Decide on the app icon and name for the stores before anything else is
   polished; both are slow to change later.
3. Then reports' PDF, then Drive backup last, since it is the only feature
   that touches the network.
