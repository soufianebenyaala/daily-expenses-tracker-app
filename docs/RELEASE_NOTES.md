# Release notes

## 1.0.0 (release candidate)

First release of Daily Expenses, a free daily expense tracker for Android and
iOS.

- Email and password accounts with email confirmation and password reset.
- Add income and expenses with a large amount keypad, category grid, optional
  title and notes, date and time. Edit and delete with confirmation.
- Home: balance, this month's income and expenses, budget progress, spending
  by category and recent transactions.
- Transactions: grouped by day, search, filters by date range, this week, type
  and category.
- Monthly budget with spent, remaining and over-budget warnings.
- Statistics: spending by category, daily and monthly trends, and comparison
  with the previous month.
- Custom categories next to the built-in ones.
- Works offline. Changes sync with your account when you're online, across
  devices, with a visible sync status.
- Settings: currency (TND by default, 3 decimals), language (English, French,
  Arabic with right-to-left layout), theme, first day of week.
- Privacy page and in-app account deletion.

## Known issues and limitations

- One wallet per account (Cash). Multiple wallets, category budgets,
  recurring transactions, exports and backups are planned for later releases.
- No exchange rates: changing the currency never converts existing amounts.
  A wallet that already has amounts keeps its currency.
- Conflicts between devices use "last change wins" per record (see
  `docs/SYNC.md`); edits to the same transaction on two offline devices keep
  only the later one.
- Budget reminders (local notifications) are not included.
- Signing out deletes this device's copy; changes not yet synced are lost
  after the warning.
- Account deletion needs a connection and cannot be undone.
- Not yet verified on physical Android and iOS devices; see the manual
  checklist in `docs/RELEASE.md`. Store IDs are Flutter defaults until changed.
