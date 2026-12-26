# ExpenseX — Personal Expense Tracker

Purple, offline-first personal expense tracker built with Flutter, GetX, Hive,
fl_chart and ScreenUtil. Bangla + English, Light/Dark theme, BDT default currency.

Features: dashboard (balance/income/expense/monthly chart/quick add),
transactions CRUD with search + type/category/date filters, 10 default
categories + custom categories, monthly & category budgets with local
notifications at 80%/100%, daily/weekly/monthly reports with income-vs-expense
and category charts, PDF/CSV export & share, versioned backup/restore with
merge preview (tombstones, double-import safe), app lock with PIN (hashed in
secure storage) + biometric unlock.

No demo data. Data stays on the device unless you export a backup.

Note: binary assets are not carried by the GitHub snapshot push. A fresh
clone is missing `assets/icon/expensex_logo.png`,
`assets/icon/expensex_splash.jpg`, `android/app/src/main/res/drawable/splash_logo.png`
and the `mipmap-*/ic_launcher*.png` icons, and the build fails with
"No file or variants found for asset: assets/icon/expensex_logo.png".
Restore those files from the logo image (or a previous build) before running.
They exist in the local project folder and in the shipped APK.

## Architecture (v1.0.0+21)

Clean architecture layers under `lib/`:

- `lib/presentation/` — controllers (GetX), views (dashboard, activity,
  analytics, budget, categories, settings, splash) and shared widgets.
- `lib/domain/` — entities, finance service and the `Store` repository
  contract. Pure Dart: no Flutter, GetX or Hive imports.
- `lib/data/` — Hive local store (box names unchanged: `transactions`,
  `categories`, `budgets`, `settings`, so existing data loads as-is) and
  backup/export/notification/PIN services.
- `lib/core/` — theme, constants, formatting utils, Bangla/English
  translations.
- `lib/app/` — composition root: binding and routes. `lib/main.dart` starts
  the app; splash goes straight to Home (no onboarding, no voice add).

Simple user choices live in Settings and persist: theme Light/Dark,
language বাংলা/English, hide balance (masks every amount), currency.
Manual income/expense add remains the way transactions are entered.
