import 'package:flutter/widgets.dart';

enum AppLang { en, bn }

/// Natural, everyday Bangla — not dictionary Bangla. If you add a string,
/// read the Bangla out loud; if you would not say it to a shopkeeper,
/// it is wrong.
const Map<String, List<String>> _s = {
  // key:            [ English,                  বাংলা ]
  'app': ['Daily Hisab', 'দৈনিক হিসাব'],
  'today': ['Today', 'আজ'],
  'ledger': ['Ledger', 'খাতা'],
  'insight': ['Insight', 'রিপোর্ট'],
  'limits': ['Limits', 'বাজেট'],
  'settings': ['Settings', 'সেটিংস'],
  'debts': ['Debts', 'ধার'],

  // Debts. "ধার" covers both directions in speech, so the two lists say
  // plainly who is waiting for whom.
  'owedToMe': ['They owe me', 'পাব'],
  'owedByMe': ['I owe', 'দেব'],
  'willCollect': ['To collect', 'পাওনা'],
  'willPay': ['To pay', 'দেনা'],
  'netDebt': ['Net', 'সবমিলিয়ে'],
  'newDebt': ['New debt', 'নতুন ধার'],
  'editDebt': ['Edit debt', 'ধার এডিট করুন'],
  'personName': ['Name', 'কার নাম'],
  'personHint': ['Who is it with?', 'কার সাথে?'],
  'lentOn': ['Date', 'তারিখ'],
  'dueOn': ['Due', 'ফেরতের তারিখ'],
  'noDueDate': ['No due date', 'তারিখ নেই'],
  'markPaid': ['Mark as settled', 'শোধ হয়েছে'],
  'markUnpaid': ['Reopen', 'আবার খোলা'],
  'settledWord': ['Settled', 'শোধ হয়েছে'],
  'overdueWord': ['Overdue', 'সময় পেরিয়েছে'],
  'saveDebt': ['Save debt', 'ধার যোগ করুন'],
  'noDebts': ['No debts', 'কোনো ধার নেই'],
  'noDebtsBlurb': [
    'Money you have lent or borrowed goes here, so you stop keeping it in your head.',
    'কাকে কত দিয়েছেন বা কার কাছে কত নিয়েছেন — সব এখানে থাকবে, মুখস্থ রাখতে হবে না।'
  ],
  'settledCount': ['Settled', 'শোধ হয়েছে'],

  // The info book.
  'infoBook': ['Info book', 'তথ্য'],
  'infoBookSub': [
    'Account numbers, papers, anything worth keeping',
    'অ্যাকাউন্ট নম্বর, কাগজপত্র, যা মনে রাখা দরকার'
  ],
  'newInfo': ['New page', 'নতুন তথ্য'],
  'editInfo': ['Edit page', 'তথ্য এডিট করুন'],
  'infoTitle': ['Title', 'নাম'],
  'infoTitleHint': ['Bank account, bike papers…', 'ব্যাংক অ্যাকাউন্ট, বাইকের কাগজ…'],
  'infoBody': ['Details', 'বিস্তারিত'],
  'infoBodyHint': ['Anything you want to remember', 'যা মনে রাখতে চান'],
  'noInfo': ['Nothing saved yet', 'এখনো কিছু নেই'],
  'noInfoBlurb': [
    'Keep the details you look up again and again — they stay on this phone only.',
    'যে তথ্যগুলো বারবার খুঁজতে হয় সেগুলো রাখুন — সব শুধু এই ফোনেই থাকবে।'
  ],
  'infoWarning': [
    'Kept in plain text on this device. Anyone who can open your phone can read it, so leave out PINs and passwords.',
    'এই ফোনে সাধারণভাবেই রাখা হয়। যে ফোন খুলতে পারবে সে পড়তে পারবে — তাই পিন বা পাসওয়ার্ড রাখবেন না।'
  ],
  'kindBank': ['Bank', 'ব্যাংক'],
  'kindVehicle': ['Vehicle', 'গাড়ি'],
  'kindDocument': ['Document', 'কাগজ'],
  'kindPerson': ['Person', 'ব্যক্তি'],
  'kindOther': ['Other', 'অন্যান্য'],
  'copied': ['Copied', 'কপি হয়েছে'],
  'copyWord': ['Copy', 'কপি'],

  'spentToday': ['Spent today', 'আজকের খরচ'],
  'moneyIn': ['Money in', 'জমা'],
  'moneyOut': ['Money out', 'খরচ'],
  'kept': ['Kept', 'জমেছে'],
  'week': ['Week', 'সপ্তাহ'],
  'perDay': ['Per day', 'প্রতিদিন'],
  'remaining': ['Remaining', 'বাকি'],
  'todaysEntries': ["Today's entries", 'আজকের হিসাব'],
  'viewAll': ['View all', 'সব দেখুন'],
  'nothingYet': ['Nothing spent yet', 'এখনো কোনো খরচ নেই'],
  'emptyBlurb': [
    "Add today's first expense and your daily, weekly and monthly pictures start building themselves.",
    'আজকের প্রথম খরচ যোগ করুন — দৈনিক, সাপ্তাহিক ও মাসিক হিসাব নিজে থেকেই তৈরি হবে।'
  ],
  'addExpense': ['Add an expense', 'খরচ যোগ করুন'],
  'worksOffline': ['Works without internet', 'ইন্টারনেট ছাড়াই চলে'],

  'newEntry': ['New entry', 'নতুন হিসাব'],
  'editEntry': ['Edit entry', 'হিসাব এডিট করুন'],
  'editAction': ['Edit', 'এডিট'],
  'deleteAction': ['Delete', 'ডিলিট'],
  'saveChanges': ['Save changes', 'আপডেট করুন'],
  'deleteQuestion': [
    'Delete this entry?',
    'এই হিসাব মুছে ফেলবেন?',
  ],
  'expense': ['Expense', 'খরচ'],
  'income': ['Income', 'আয়'],
  'amount': ['Amount', 'কত টাকা'],
  'amountReceived': ['Amount received', 'কত টাকা পেলেন'],
  'saveEntry': ['Save entry', 'খরচ যোগ করুন'],
  'saveIncome': ['Save income', 'আয় যোগ করুন'],
  'cancel': ['Cancel', 'বাতিল'],
  'note': ['Note', 'নোট'],
  'optional': ['Optional', 'না দিলেও চলবে'],
  'more': ['More', 'আরও'],
  'cash': ['Cash', 'নগদ'],
  'bank': ['Bank', 'ব্যাংক'],
  'bkash': ['bKash', 'বিকাশ'],

  'search': ['Search entries', 'খুঁজুন'],
  'all': ['All', 'সব'],
  'inThisMonth': ['In this month', 'এ মাসে জমা'],
  'outThisMonth': ['Out this month', 'এ মাসে খরচ'],
  'noEntries': ['No entries yet', 'এখনো কিছু নেই'],
  'undo': ['Undo', 'ফিরিয়ে আনুন'],
  'deleted': ['Entry deleted', 'হিসাব মুছে গেছে'],

  'whereItWent': ['Where it went', 'কোথায় খরচ হলো'],
  'dayByDay': ['Day by day', 'প্রতিদিনের খরচ'],
  'inVsOut': ['In vs out', 'জমা ও খরচ'],
  'taka': ['Taka', 'টাকা'],
  'other': ['Other', 'অন্যান্য'],
  'avg': ['avg', 'গড়'],
  'monthWord': ['Month', 'মাস'],
  'yearWord': ['Year', 'বছর'],
  'weekWord': ['Week', 'সপ্তাহ'],
  'exportCsv': ['Export CSV', 'CSV এক্সপোর্ট'],
  'pdf': ['PDF', 'পিডিএফ'],

  'leftToSpend': ['Left to spend', 'খরচ করা যাবে'],
  'spent': ['Spent', 'খরচ'],
  'safeADay': ['Safe a day', 'দিনে চলবে'],
  'projected': ['Projected', 'মাস শেষে'],
  'byCategory': ['By category', 'খাত অনুযায়ী'],
  'addLimit': ['Add a limit', 'বাজেট যোগ করুন'],
  'clearDay': ['Clear', 'বাদ দিন'],
  'profileData': ['Profile & data', 'প্রোফাইল ও ডেটা'],
  'resetRow': ['Reset', 'রিসেট করুন'],
  'resetSub': [
    'Clears every entry, debt and note. Your categories, budgets and settings stay.',
    'সব হিসাব, ধার ও তথ্য মুছে যাবে। খাত, বাজেট আর সেটিংস যেমন আছে তেমনই থাকবে।'
  ],
  'resetQ': ['Clear all records?', 'সব হিসাব মুছে ফেলবেন?'],
  'resetBody': [
    'Every entry, debt and note goes. This cannot be undone — take a backup first if you are not sure.',
    'সব হিসাব, ধার আর তথ্য চলে যাবে। এটা আর ফেরানো যাবে না — নিশ্চিত না হলে আগে ব্যাকআপ নিন।'
  ],
  'resetDone': ['Records cleared', 'সব হিসাব মুছে গেছে'],
  'deleteRow': ['Delete everything', 'সব ডিলিট করুন'],
  'deleteSub': [
    'Back to a fresh install — records, categories, passcode, all of it',
    'একদম নতুন অ্যাপের মতো — হিসাব, খাত, পাসকোড, সবকিছু'
  ],
  'deleteQ': ['Delete everything?', 'সবকিছু ডিলিট করবেন?'],
  'deleteBody': [
    'Records, categories, budgets, your passcode and every setting. The app returns to how it was on the first day. This cannot be undone.',
    'হিসাব, খাত, বাজেট, পাসকোড আর সব সেটিংস। অ্যাপটা প্রথম দিনের মতো হয়ে যাবে। এটা আর ফেরানো যাবে না।'
  ],
  'deleteDone': ['Everything deleted', 'সবকিছু ডিলিট হয়েছে'],
  'customColour': ['Mix your own', 'নিজের রং'],
  'pickColour': ['Pick a colour', 'রং বেছে নিন'],
  'hue': ['Colour', 'রং'],
  'saturation': ['Richness', 'গাঢ়তা'],
  'lightness': ['Brightness', 'উজ্জ্বলতা'],
  'useColour': ['Use this colour', 'এই রং ব্যবহার করুন'],
  'textSize': ['Text size', 'লেখার আকার'],
  'textSizeSub': [
    'Makes every word in the app bigger or smaller',
    'অ্যাপের সব লেখা বড় বা ছোট হবে'
  ],
  'textSizeSample': ['The quick brown fox', 'আজকের হিসাব লিখে রাখুন'],
  'reset': ['Reset', 'আগের মতো'],
  'pickDay': ['Pick a day', 'দিন বেছে নিন'],
  'carryForward': ['Carry unspent forward', 'বাকি টাকা পরের মাসে'],
  'onTrack': ['On track', 'ঠিক আছে'],
  'closeToLimit': ['Close to the limit', 'প্রায় শেষ'],
  'overBy': ['over', 'বেশি'],
  'left': ['left', 'বাকি'],
  'daysToGo': ['days to go', 'দিন বাকি'],
  'noLimits': ['No limits set yet', 'এখনো কোনো বাজেট নেই'],
  'monthlyTarget': ['Monthly target', 'মাসিক বাজেট'],
  'setTarget': ['Set the target', 'বাজেট ঠিক করুন'],
  'save': ['Save', 'সংরক্ষণ করুন'],

  'exportBackup': ['Export & backup', 'এক্সপোর্ট ও ব্যাকআপ'],
  'exportPdfRow': ['Make a report — PDF', 'রিপোর্ট তৈরি করুন — PDF'],
  'exportPdf': ['Report — PDF', 'রিপোর্ট — PDF'],
  'exportPdfSub': [
    'This month: totals and where it went, by category',
    'এই মাসের মোট আয়-খরচ, আর কোন খাতে কত',
  ],
  'statement': ['Statement', 'হিসাবের কাগজ'],
  'byCategoryHeading': ['By category', 'খাত অনুযায়ী'],
  'colCount': ['Count', 'সংখ্যা'],
  'colShare': ['Share', 'ভাগ'],
  'colTotal': ['Total', 'মোট'],
  'otherCategories': ['Other', 'অন্যান্য'],
  'pickSpan': ['Which period', 'কোন সময়ের হিসাব'],
  'spanToday': ['Today', 'আজ'],
  'spanYesterday': ['Yesterday', 'গতকাল'],
  'spanLast3Days': ['Last 3 days', 'গত ৩ দিন'],
  'spanLast7Days': ['Last 7 days', 'গত ৭ দিন'],
  'spanLast15Days': ['Last 15 days', 'গত ১৫ দিন'],
  'spanLastWeek': ['Last week', 'গত সপ্তাহ'],
  'spanLastMonth': ['Last month', 'গত মাস'],
  'spanLast3Months': ['Last 3 months', 'গত ৩ মাস'],
  'spanLast6Months': ['Last 6 months', 'গত ৬ মাস'],
  'spanLastYear': ['Last one year', 'গত এক বছর'],
  'spanAllTime': ['All time', 'সব সময়ের'],
  'colDate': ['Date', 'তারিখ'],
  'colCategory': ['Category', 'খাত'],
  'colAccount': ['Account', 'মাধ্যম'],
  'colAmount': ['Amount', 'টাকা'],
  'madeOn': ['Made on', 'তৈরি'],
  'keptOnDevice': [
    'Kept on this device. Nothing was sent anywhere.',
    'সব কিছু এই যন্ত্রেই আছে। কোথাও পাঠানো হয়নি।',
  ],
  'preparing': ['Preparing…', 'তৈরি হচ্ছে…'],
  'exportCsvRow': ['Export all data — CSV', 'সব তথ্য এক্সপোর্ট — CSV'],
  'exportCsvSub': [
    'Every entry from the beginning, for Excel or Sheets',
    'শুরু থেকে সব হিসাব — এক্সেল বা শিটে খোলার জন্য'
  ],
  'backupRow': ['Export as .hisab', '.hisab এক্সপোর্ট করুন'],
  'backupSub': [
    'The whole account — every entry, debt, budget and note',
    'পুরো অ্যাকাউন্টের হিসাব — সব হিসাব, ধার, বাজেট ও তথ্য'
  ],
  'restoreRow': ['Import a .hisab file', '.hisab ফাইল ইমপোর্ট করুন'],
  'restoreSub': [
    'Warning: everything on this phone is erased first',
    'সাবধান: এই ফোনের বর্তমান সব তথ্য মুছে যাবে'
  ],
  'backupNow': ['Save as .json', '.json ফাইল সংরক্ষণ করুন'],
  'lastBackup': ['Last backup', 'শেষ ব্যাকআপ'],
  'neverBackedUp': ['Take your first backup', 'প্রথমবার ব্যাকআপ নিন'],
  'backedUpToday': ['Backed up today', 'আজ ব্যাকআপ নিয়েছেন'],
  // '3 days ago' / '২ মাস আগে ব্যাকআপ নিয়েছেন' — the count and the
  // word for the unit are filled in, so Bangla keeps its order.
  'backedUpAgo': ['Backed up {n} {unit} ago', '{n} {unit} আগে ব্যাকআপ নিয়েছেন'],
  'dayWord': ['day', 'দিন'],
  'daysWord': ['days', 'দিন'],
  'monthsWord': ['months', 'মাস'],
  'neverBackedUpSub': [
    'Lose this phone and {n} {entries} go with it',
    'ফোনটা হারালে {n} {entries} আর ফিরে পাবেন না'
  ],
  'backedUpSub': [
    'Keep the file somewhere else too — Drive, email, a pen drive',
    'ফাইলটা অন্য কোথাও রেখে দিন — ড্রাইভ, ইমেইল বা পেনড্রাইভে'
  ],
  'entriesOnPhone': ['live only on this phone', 'হিসাব শুধু এই ফোনেই আছে'],
  'entryWord': ['entry', 'হিসাব'],
  'entriesWord': ['entries', 'হিসাব'],
  'preferences': ['Preferences', 'সাধারণ'],
  'language': ['Language', 'ভাষা'],
  'currency': ['Currency', 'মুদ্রা'],
  'monthStartsOn': ['Month starts on', 'মাস শুরু হয়'],
  'dayN': ['Day', 'তারিখ'],
  'appearance': ['Theme', 'থিম'],
  'lightMode': ['Light', 'লাইট'],
  'darkMode': ['Dark', 'ডার্ক'],
  'systemMode': ['Default', 'ডিফল্ট'],
  'madeBy': ['Made with', 'ভালোবেসে বানিয়েছেন'],
  'madeByName': ['by Akram Hossain', 'আকরাম হোসেন'],
  'fullyOffline': [
    'Fully offline · nothing leaves this phone',
    'সম্পূর্ণ অফলাইন · কিছুই ফোনের বাইরে যায় না'
  ],
  'version': ['version', 'ভার্সন'],

  'categories': ['Categories', 'খাত'],
  'newWord': ['New', 'নতুন'],
  'categoriesSub': [
    'Add your own, hide the ones you never use',
    'নিজের খাত যোগ করুন, অপ্রয়োজনীয়গুলো লুকান'
  ],
  'expenseCategories': ['Expense categories', 'খরচের খাত'],
  'incomeSources': ['Income sources', 'আয়ের উৎস'],
  'addCategory': ['Add a category', 'নতুন খাত'],
  'addIncomeSource': ['Add an income source', 'নতুন উৎস'],
  'editCategory': ['Edit', 'এডিট'],
  'general': ['General', 'সাধারণ'],
  // Short enough for a quarter of the tab strip; the section heading
  // inside the pane still says the long version.
  'exportTab': ['Export', 'এক্সপোর্ট'],
  'themeColour': ['Theme colour', 'থিমের রং'],
  'passcode': ['Passcode', 'পাসকোড'],
  'passcodeOff': ['Off', 'বন্ধ'],
  'passcodeOn': ['On', 'চালু'],
  'enterPasscode': ['Enter your passcode', 'পাসকোড দিন'],
  'choosePasscode': ['Choose a passcode', 'পাসকোড ঠিক করুন'],
  'repeatPasscode': ['Type it again', 'আবার দিন'],
  'passcodeHint': [
    'At least 4 digits. It also locks your backup files.',
    'অন্তত ৪ সংখ্যা। এটা দিয়েই ব্যাকআপ ফাইলও লক হবে।',
  ],
  'wrongPasscode': ['That is not it. Try again.', 'ভুল হয়েছে। আবার দিন।'],
  'passcodeMismatch': ['The two did not match.', 'দুটো মেলেনি।'],
  'recoveryTitle': ['Write this down', 'এটা লিখে রাখুন'],
  'recoveryBody': [
    'This code is the only way in if you forget your passcode. '
        'You will not be able to see it after this.',
    'পাসকোড ভুলে গেলে এই কোডই একমাত্র উপায়। এর পর এটি আর দেখতে পাবেন না।',
  ],
  'savedIt': ['OK', 'ঠিক আছে'],
  'setPasscode': ['Set a passcode', 'পাসকোড দিন'],
  'changePasscode': ['Change passcode', 'পাসকোড বদলান'],
  'removePasscode': ['Remove passcode', 'পাসকোড তুলে দিন'],
  'passcodeSub': [
    'Asked for on a new device, and again every 7 days',
    'নতুন ফোনে আর প্রতি ৭ দিনে একবার লাগবে',
  ],
  'removePasscodeQ': [
    'Remove the passcode?',
    'পাসকোড তুলে দেবেন?',
  ],
  'removePasscodeBody': [
    'The app will open without asking, and new backups will not be '
        'encrypted.',
    'অ্যাপ আর কিছু জিজ্ঞেস করবে না, আর নতুন ব্যাকআপ এনক্রিপ্ট হবে না।',
  ],
  'backupLocked': ['Locked with your passcode', 'পাসকোড দিয়ে লক করা'],
  'backupPasscodeNeeded': [
    'This backup is locked. Enter the passcode it was made with.',
    'এই ব্যাকআপ লক করা। যে পাসকোড দিয়ে বানানো, সেটা দিন।',
  ],
  'backupWrongPasscode': [
    'That passcode does not open this file.',
    'এই পাসকোডে ফাইলটা খুলছে না।',
  ],
  'nameLabel': ['Name', 'নাম'],
  'iconLabel': ['Icon', 'আইকন'],
  'colourLabel': ['Colour', 'রং'],
  'hide': ['Hide', 'লুকান'],
  'unhide': ['Show again', 'আবার দেখান'],
  'hidden': ['Hidden', 'লুকানো'],
  'remove': ['Remove', 'মুছে ফেলুন'],
  'keptBecauseUsed': [
    'It has entries behind it, so it was hidden instead of removed.',
    'এতে হিসাব আছে, তাই মুছে না ফেলে লুকানো হয়েছে।'
  ],
  'usedBy': ['entries', 'টি হিসাব'],
  'nameNeeded': ['Give it a name first', 'আগে একটি নাম দিন'],
  'yesterday': ['Yesterday', 'গতকাল'],
  'thisMonth': ['This month', 'এ মাসে'],
  'restoreWarning': [
    'This replaces every entry on this phone. It cannot be undone.',
    'এই ফোনের সব হিসাব বদলে যাবে। এটা আর ফেরানো যাবে না।'
  ],
  'replaceEverything': ['Replace everything', 'সব বদলে দিন'],
  'restored': ['Restored', 'ফিরিয়ে আনা হয়েছে'],
  'nothingToExport': ['Nothing to export yet', 'এখনো রপ্তানির কিছু নেই'],
};

class L {
  const L(this.lang);

  final AppLang lang;

  int get _i => lang == AppLang.bn ? 1 : 0;

  static const _seededAccounts = {'cash', 'bkash', 'bank'};

  /// Seeded accounts read from the strings table; a user's own account
  /// keeps the name they gave it.
  String accountName(String key, String fallback) =>
      _seededAccounts.contains(key) ? t(key) : fallback;

  String t(String key) {
    final v = _s[key];
    assert(v != null, 'Missing string: $key');
    return v == null ? key : v[_i];
  }

  bool get isBn => lang == AppLang.bn;

  /// Bangla uses its own digits. A Bangla UI with Latin numerals looks
  /// half-finished, and money is most of this app.
  String digits(String input) {
    if (!isBn) return input;
    const bn = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
    final b = StringBuffer();
    for (final code in input.codeUnits) {
      if (code >= 48 && code <= 57) {
        b.write(bn[code - 48]);
      } else {
        b.writeCharCode(code);
      }
    }
    return b.toString();
  }

  static const months = [
    ['January', 'জানুয়ারি'],
    ['February', 'ফেব্রুয়ারি'],
    ['March', 'মার্চ'],
    ['April', 'এপ্রিল'],
    ['May', 'মে'],
    ['June', 'জুন'],
    ['July', 'জুলাই'],
    ['August', 'আগস্ট'],
    ['September', 'সেপ্টেম্বর'],
    ['October', 'অক্টোবর'],
    ['November', 'নভেম্বর'],
    ['December', 'ডিসেম্বর'],
  ];

  static const weekdays = [
    ['Monday', 'সোমবার'],
    ['Tuesday', 'মঙ্গলবার'],
    ['Wednesday', 'বুধবার'],
    ['Thursday', 'বৃহস্পতিবার'],
    ['Friday', 'শুক্রবার'],
    ['Saturday', 'শনিবার'],
    ['Sunday', 'রবিবার'],
  ];

  String month(int m) => months[m - 1][_i];

  String monthShort(int m) {
    final full = month(m);
    return isBn ? (m == 12 ? 'ডিসে' : full) : full.substring(0, 3);
  }

  String weekday(DateTime d) => weekdays[d.weekday - 1][_i];

  /// "Thursday, 11 December"
  String longDate(DateTime d) =>
      digits('${weekday(d)}, ${d.day} ${month(d.month)}');

  /// "11 Dec 2026"
  String shortDate(DateTime d) =>
      digits('${d.day} ${monthShort(d.month)} ${d.year}');
}

/// Makes [L] reachable from any widget without passing it down by hand.
class Strings extends InheritedWidget {
  const Strings({super.key, required this.l, required super.child});

  final L l;

  static L of(BuildContext context) {
    final w = context.dependOnInheritedWidgetOfExactType<Strings>();
    return w?.l ?? const L(AppLang.en);
  }

  @override
  bool updateShouldNotify(Strings oldWidget) => oldWidget.l.lang != l.lang;
}

extension StringsOf on BuildContext {
  L get l => Strings.of(this);
  String tr(String key) => Strings.of(this).t(key);
}
