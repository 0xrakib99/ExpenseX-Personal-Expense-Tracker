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

Note: the app icon PNGs and other binary assets are not carried by the GitHub
snapshot push; regenerate from `assets/icon.png` if a fresh clone shows the
default icon.
