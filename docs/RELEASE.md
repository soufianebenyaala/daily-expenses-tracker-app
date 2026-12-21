# Release guide (T71-T72)

## Identity

| | Android | iOS |
|---|---|---|
| App name | Daily Expenses (`AndroidManifest.xml`) | Daily Expenses (`CFBundleDisplayName`) |
| ID | `com.soufianebenyaala.daily_expenses_tracker` | `com.soufianebenyaala.dailyExpensesTracker` |
| Auth deep link | `com.soufianebenyaala.dailyexpenses://auth-callback` | same (`CFBundleURLTypes`) |
| Version | `version:` in `pubspec.yaml` (`1.0.0+1`) | same |

The store IDs are Flutter's defaults. They become permanent once the app is
published, so change them before the first upload if you want other ones.

Icons and the splash screen are generated from `assets/branding/`:

```bash
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

The images are the "Ledger receipt" logo (ink `#2F3A8F` tile, saffron coin).
After regenerating, revert the tool's unrelated rewrites of
`ios/Runner/Info.plist` and `ios/Runner.xcodeproj/project.pbxproj`.

## Permissions

Android: `INTERNET` (sync with Supabase) and `ACCESS_NETWORK_STATE`
(connectivity hints for sync). iOS needs no permission prompts. There is no
camera, location, contacts, notifications or tracking.

## Supabase before release

1. Apply every migration in `supabase/migrations/` to the production project,
   in order. Check with the Supabase dashboard (Database → Migrations) or
   `list_migrations`.
2. Authentication → URL configuration: add
   `com.soufianebenyaala.dailyexpenses://auth-callback` to the redirect URLs.
3. Authentication → Email: keep email confirmation on and set the email
   templates and sender.
4. Run the Security Advisor and fix any finding.
5. Two-account check against the real API (not possible from CI): create two
   test accounts, sign in as A and add an expense, then as B confirm that
   `GET /rest/v1/transactions` returns nothing of A's and that inserting a
   transaction with A's `wallet_id` is refused. Delete both test accounts
   afterwards from Settings → Privacy and data.

## Build

```bash
cp env/example.json env/prod.json      # production URL + publishable key
python3 tool/check_no_secrets.py       # must print "No Supabase secret keys"

# Android (needs the Android SDK)
cp android/key.properties.example android/key.properties   # fill in
flutter build appbundle --release --dart-define-from-file=env/prod.json
flutter build apk --release --dart-define-from-file=env/prod.json  # sideload test

# iOS (needs macOS + Xcode, signing team set in Xcode)
flutter build ipa --release --dart-define-from-file=env/prod.json

python3 tool/check_no_secrets.py build  # scan the built artifacts too
```

Android signing: create an upload key once and keep it safe (losing it means
asking Google to reset it):

```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA \
  -keysize 2048 -validity 10000 -alias upload
```

Without `android/key.properties` a release build is signed with the debug key:
fine for testing, refused by Google Play.

`APP_ENV: production` requires an https Supabase URL, and the app refuses
secret keys. The debug banner is hidden in production builds.

## Store privacy answers (must match the app)

Data the app handles, all linked to the user's account, none used for
tracking, advertising or shared with third parties:

| Data | Why | Where |
|---|---|---|
| Email address | Account sign-in (Supabase Auth) | Supabase Auth |
| Financial info: amounts, categories, notes, budgets | App functionality | Device + user's Supabase rows |
| Preferences (currency, language, theme, week start) | App functionality | Device + profile row |

- Encrypted in transit (https). The user can delete the account and all data
  in the app (Settings → Privacy and data → Delete account), see
  `docs/PRIVACY.md`.
- No analytics, crash reporting, ads or third-party SDKs that collect data.
- Google Play Data safety: "Personal info → Email address" and "Financial info
  → Other financial info", collected, not shared, required, deletable.
- App Store privacy label: "Contact Info → Email Address" and "Financial Info"
  under "Data Linked to You", purpose "App Functionality". No tracking.

## Manual acceptance on devices (T70)

Run on one Android phone and one iPhone with a production-like project:

1. Sign up, confirm the email link opens the app, sign in.
2. Add an expense: it appears on Home at once with the right balance.
3. Edit it, delete another one, check Home and Transactions.
4. Turn on airplane mode, add an income, reopen the app: it is still there and
   Settings shows changes waiting.
5. Turn airplane mode off: the status changes to "All changes are saved".
6. Sign in on the second device: the same transactions and balance appear.
7. Switch the language to Arabic: layout is right-to-left and usable.
8. Sign out: the warning appears if anything is unsynced; after signing out,
   signing in as another account shows none of the first account's data.

The in-process version of this flow runs in CI
(`test/acceptance/acceptance_flow_test.dart`).
