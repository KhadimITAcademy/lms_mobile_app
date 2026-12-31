# CHANGELOG – ITACADEMYLMS mobile app

Every phase is written here while the work is done: what was added or changed,
and in which file. Screen IDs (F.., S.., I..) match the spec
`../ITACADEMYLMS_Mobile_App_Documentation.pdf`.

---

## Google Play build 18, v1.0.17+18 (31 Dec 2026)

- Android package **`com.itacademypro.lms`** (Play Console name): `applicationId`, `namespace`, `MainActivity`. Same upload key,
  same website and API address. iOS / macOS keep their bundle id.
- `FeatureFlags.examSales` (off): no Vouchers / Exams tabs (visitors get a Blog tab), home buttons and banner, NCTA, voucher
  offers, requests and checkouts; their routes open the home screen. Owned vouchers and bookings can still be opened.
- `FeatureFlags.reviews` (off): no course reviews, ratings, rating filter, student quotes, My Reviews or blog comments.
- **Report** on course, blog and instructor pages (`widgets/report_button.dart`): support ticket form, or the contact form for
  visitors, with name and link filled in. The ticket list and ticket chat stay closed with `FeatureFlags.chat`.
- Terms & Conditions and Privacy Policy must be accepted before every new account: sign up (as before), guest checkout and
  "Continue with Apple" (`widgets/terms_check.dart`).
- Tests: new `test/play_build18_test.dart`.
- Server: needs the website deploy (contact form accepts links to the site itself) and SQL 32 (package name for Google Play).

---
## Signed Google Play bundle v1.0.16+17 (31 Dec 2026)

- Upload key made (outside the project, alias `upload`); `flutter build appbundle --release --obfuscate
  --split-debug-info=build/symbols/v1.0.16 --dart-define=API_BASE_URL=https://lms.itacademypro.com`, 60.8 MB.
- Checked: signed with the upload key (certificate "IT Academy Pro", SHA-256 `54:84:7B:78:…:8E:2E:54`), live server address,
  no local address. An x64 build of the same code was opened on the emulator against the live server.
- Store files on the Desktop, `LMS APPLICATION\Play Store`: bundle, icon 512, feature graphic, 6 screenshots, Play Console guide.
- SQL 31 and the website part are live.

---
## Privacy Policy and account removal on the website (31 Dec 2026), no app code change

- The Delete Account button's page `/privacy-policy#delete-account` now has its section: steps, what is deleted, what is kept,
  and an email address for people who cannot log in. `GET /api/v1/pages/policy/privacy` returns the same text.
- Students send the request on the website (My Profile > Settings); an admin approves it. A removed account loses its app
  tokens at once and cannot log in to the app.
- Needs SQL 31 and the website deploy on live. The signed `.aab` still waits for the upload key.

---
## Google Play closed testing build v1.0.16+17 (30 Dec 2026)

- App name on the phone **IT Academy Pro LMS**; package stays `lms.itacademypro.com` (same as Play Console);
  compileSdk / targetSdk 36 written in `android/app/build.gradle.kts`.
- Release signing with an upload key from `android/key.properties`; no key = unsigned, never the debug key.
  `key.properties`, `*.jks`, `*.keystore` in `.gitignore`.
- New `core/config/feature_flags.dart`: `FeatureFlags.chat` (off) hides messages, AI chatbot, WhatsApp and support
  tickets, and their routes open the home screen.
- New `core/payments/payment_rules.dart`: Android offers only Google Play Billing; card, bank transfer and the
  website's payment page are gone there. iOS / macOS unchanged.
- Settings: Privacy Policy and Delete Account open the web pages (the password dialog in the app is gone).
- Tests: new `test/play_release_test.dart`.

---
## Live build v1.0.15+16 (15 Dec 2026)

- Version 1.0.14+15 → **1.0.15+16** (`pubspec.yaml`). Contains Apple In-App Purchase (iOS) + Sign in with Apple
  (iOS / Android) code; on Android the app works as before until the admin turns Apple login on (Services ID).
- `flutter build apk --release --target-platform android-arm,android-arm64 --obfuscate
  --split-debug-info=build/symbols/v1.0.15 --dart-define=API_BASE_URL=https://lms.itacademypro.com`
- APK 41.4 MB, package `lms.itacademypro.com`, versionCode 16; live address checked inside the APK (no `10.0.2.2`).
- Copied to **Desktop\LMS APPLICATION\IT-Academy-LMS-v1.0.15.apk**.
- Note: the new server parts (`auth/apple`, App Store) need the `lms_changes` deploy + SQL 29 on live.

---
## Sign in with Apple (15 Dec 2026) · v1.0.14+15 (in build 1.0.15)

"Continue with Apple" on the Log in and Sign up screens when the admin turned Apple login on
(admin > Settings > Social login > Apple login). Laravel side: `lms/completed/work-done-mobile-api.md`
→ Sign in with Apple – mobile app.

- New packages `sign_in_with_apple` (8.2.0) and `crypto` (nonce SHA-256).
- New `core/auth/apple_sign_in.dart` – `AppleSignIn.shownFor(settings)` (iOS: always when on; Android: only with a
  Services ID; macOS / others: no button), `signIn()` (random nonce, Apple gets its SHA-256; Android uses
  `WebAuthenticationOptions` with the Services ID + the server's return URL), `AppleSignInResult`, `AppleSignInCanceled`.
- `models/app_settings_model.dart` – `appleLogin`, `appleServiceId`, `appleRedirectUrl` (from `apple_login` in app/settings).
- `core/network/api_endpoints.dart` – `appleLogin` (`/v1/auth/apple`); `data/repositories/auth_repository.dart` – `appleLogin()`;
  `controllers/auth_controller.dart` – `loginWithApple()` (token + user saved like the email login).
- `views/public/auth_views.dart` – black "Continue with Apple" button above the Google / Facebook ones; closing Apple's
  sheet says nothing, server errors show in a snackbar, success → "Welcome back" / "Welcome!" and the app opens.
- Android: `AndroidManifest.xml` – `SignInWithAppleCallback` activity (`signinwithapple://callback`).
- iOS: new `ios/Runner/Runner.entitlements` (`com.apple.developer.applesignin` = Default) + `CODE_SIGN_ENTITLEMENTS`
  in the Runner Debug / Release / Profile settings. The App ID needs "Sign in with Apple" in the Apple developer account.
- Tests: new `test/apple_login_test.dart` (settings, nonce, login saves token, bad token). 848 tests pass, analyze clean.
- Checked on the Android emulator (MobAI): button shows, opens `appleid.apple.com` in Chrome, closing returns to the app.

---
## Apple In-App Purchase + iOS / macOS app (15 Dec 2026) · v1.0.14+15 (no new build yet)

Pay with Apple In-App Purchase in the iOS app (never on the website), and the iOS + macOS projects made
ready to build on a Mac (iPhone / iPad `.ipa`, Mac `.dmg`). Laravel side:
`lms/completed/work-done-mobile-api.md` → Apple In-App Purchase. The app shows the payment methods the
admin turned on: Apple In-App Purchase on → the iOS app shows only that; off → the website gateways
(Apple Pay included). Android is unchanged (Google Play rule as before).

### Server knows the platform
- `core/network/api_client.dart` – every request sends **`X-App-Platform`** (`android` / `ios` / `macos` /
  `windows` / `linux` / `web`, `ApiClient.platform`). The server offers Google Play only to Android and
  Apple In-App Purchase only to iOS. Older APKs send nothing = Android.

### Purchase
- New direct package `in_app_purchase_storekit` (already there through `in_app_purchase`).
- New `core/payments/app_store_billing.dart`
  - `AppleStore` (fake in tests) / `StoreKitAppleStore`: StoreKit 2, **iOS only**; buys the consumable
    with the order's account token (UUID from the server) as `appAccountToken`; the transaction is
    **finished only after the server said paid**.
  - `AppStoreCheckout.pay(order)`: `GET …/app-store` → App Store → `POST …/app-store/verify`
    (transaction id) → order. Messages: purchases not allowed (Screen Time / not signed in), price not
    set up in App Store Connect (shows the product id), cancelled, pending (Ask to Buy), App Store
    unreachable, server errors.
  - `recover(order)`: a paid but unverified transaction stays unfinished in StoreKit with the order's
    token, so it is verified on the next Pay tap or on "Already paid? Check status".
- `models/checkout_models.dart` – `PayMethod.isAppStore`, new `AppStoreProduct`.
- `data/repositories/checkout_repository.dart` – `appStoreProduct()`, `appStoreVerify()`;
  `core/network/api_endpoints.dart` – the 2 addresses.
- `views/public/cart_checkout_views.dart` – `OrderPayPanel`: Apple icon, "Pay $X with App Store",
  "Secure payment with your Apple ID (App Store).", paid → result page; pending / error → dialog.
- `views/public/payment_web_view.dart` – **Apple Pay** (website gateway, Square) on iPhone / iPad opens
  in the in-app Safari view (Apple Pay does not work inside an app WebView), then "I have finished" →
  order status.

### iOS project
- Bundle id `com.example.lmsMobileApp` → **`lms.itacademypro.com`** (same as Android); RunnerTests
  `lms.itacademypro.com.RunnerTests`.
- `Info.plist`: name **"LMS ITACADEMY PRO"**, photo library + camera texts (uploads), local network
  allowed for `http://` test servers (live = https), `ITSAppUsesNonExemptEncryption` = false (no export
  question in App Store Connect), `LSApplicationQueriesSchemes` (links).
- New `ios/Podfile` (Flutter template, `platform :ios, '15.0'`). iPhone + iPad (unchanged).
- App icons = the website logo on white (like the Android icon), all sizes incl. 1024.

### macOS project (DMG)
- `macos/Runner/Configs/AppInfo.xcconfig`: name "LMS ITACADEMY PRO", bundle id `lms.itacademypro.com`.
- Entitlements (Debug + Release): network client, user-selected files + Downloads (uploads, invoice
  PDF), print. New `macos/Podfile` (`platform :osx, '12.0'`). Icons = website logo.
- Payments on the Mac: the website gateways in the browser (Apple In-App Purchase is iPhone / iPad only).

### Build scripts (Mac only)
- `IOS_MAC_BUILD.md`: step by step on a Mac (Xcode, CocoaPods, run on a cable-connected iPhone, .ipa →
  TestFlight, .dmg). Source for the Mac zipped to `Desktop\LMS APPLICATION\LMS-iOS-Mac-source-v1.0.14.zip`
  (without build / .dart_tool).
- Admin side (no app change): Payment History shows **Paid from** (Website / Android app / iOS app) and the
  Google / Apple order number; new admin page **App Store purchases** (Laravel record).
- `tool/build_ios_ipa.sh` → `build/ios/ipa/*.ipa` (TestFlight / App Store).
- `tool/build_macos_dmg.sh` → `dist/LMS-ITACADEMY-PRO-<version>.dmg` (universal: Apple silicon + Intel;
  optional Developer ID signing + notarization).
- Not built here: this PC is Windows (no Xcode).

### Tests
- New `test/app_store_billing_test.dart` (10): JSON, platform header, paid flow (token as appAccountToken,
  verify body, finished after paid), product missing, cancelled / pending / not allowed / store error
  (never finished), server: other order / unreachable / already paid / off, recover, checkout button →
  paid, product missing dialog, small phone / large font / landscape.
- **844 tests, all passing** (responsive audit included). `flutter analyze`: no issues.

---

## Live build v1.0.14+15 (14 Dec 2026)

- `pubspec.yaml` 1.0.13+14 → **1.0.14+15**, `AppConfig.appVersion` → 1.0.14.
- `flutter build apk --release --target-platform android-arm,android-arm64 --obfuscate
  --split-debug-info=build/symbols/v1.0.14 --dart-define=API_BASE_URL=https://lms.itacademypro.com`
  → 41.3 MB. Checked: package `lms.itacademypro.com`, "LMS ITACADEMY PRO", version 1.0.14 (15),
  `BILLING` permission, the live address inside (no local address).
- Copied to **Desktop\LMS APPLICATION\IT-Academy-LMS-v1.0.14.apk**.
- Has everything from 14 Dec: Google Play Billing, Remember me, home footer, voucher list +
  dashboard cards. New package = installs as a **new app** next to the old "IT Academy LMS".
- Signed with the debug key (fine for sharing; Play Store needs an upload key).

## Log In: "Remember me" (14 Dec 2026) · app only

- New package `flutter_secure_storage`; new `core/storage/saved_login.dart` (`SavedLogin`):
  email + password kept **encrypted** (Android Keystore), not in shared preferences.
- `views/public/auth_views.dart` – Log In: "Remember me" checkbox next to "Forgot password?".
  Ticked + successful login = saved; next time the Log In screen fills both in and the box is
  ticked. Unticked + login = the saved login is removed.
- New `test/remember_me_test.dart` (2). **834 tests, all passing**, `flutter analyze` clean.
  Checked on the emulator.

## Google Play Billing (14 Dec 2026) · v1.0.13+14 (no new APK yet)

Pay with Google Play in the Android app (never on the website). Laravel side:
`lms/completed/work-done-mobile-api.md` → Google Play Billing. When the admin turns Google Play
on, the server sends only `googleplay` as payment method, so the app shows only that.

### Package + app name
- `android/app/build.gradle.kts` – `namespace` + `applicationId` `com.example.lms_mobile_app` →
  **`lms.itacademypro.com`** (as the domain, the user's choice; Play Store does not take
  `com.example.*`; same as the admin's Google Play `package_name`).
- `MainActivity.kt` moved to `kotlin/lms/itacademypro/com/` (package line changed).
- `AndroidManifest.xml` – app name on the phone "IT Academy LMS" → **"LMS ITACADEMY PRO"**.
- With a new package the phone installs it as a **new app** (not an update over v1.0.13).
  iOS bundle id not changed.

### Purchase
- New packages `in_app_purchase` + `in_app_purchase_android` (adds the `BILLING` permission).
- New `core/payments/google_play_billing.dart`
  - `PlayStore` (fake in tests) / `InAppPlayStore`: Google Play through the plugin, **Android
    only**; buys a consumable with the order ref as the account id, `autoConsume: false` (the
    server consumes after it gave the order; if it cannot, Google refunds by itself in 3 days).
  - `GooglePlayCheckout.pay(order)`: `GET …/google-play` (product `lms_<cents>`) → Google Play →
    `POST …/google-play/verify` → order. Messages: Play not on the phone, price not set up in
    Play Console (shows the product id), cancelled, pending, Google unreachable, server errors.
  - `recover(order)`: a purchase that was paid but not verified (no internet, app closed) stays
    owned in Google Play with its order ref, so it is verified on the next Pay tap or on
    "Already paid? Check status". "Item already owned" by an older order: that one is verified for
    its own order first, then the new purchase starts.
- `models/checkout_models.dart` – `PayMethod.isGooglePlay`, new `GooglePlayProduct`.
- `data/repositories/checkout_repository.dart` – `googlePlayProduct()`, `googlePlayVerify()`;
  `core/network/api_endpoints.dart` – the 2 addresses.
- `views/public/cart_checkout_views.dart` – `OrderPayPanel`: Google Play icon, button
  "Pay $X with Google Play", "Secure payment with Google Play.", paid → result page; pending /
  error → dialog (no spinner behind it); "Already paid? Check status" recovers first.

### Tests
- New `test/google_play_billing_test.dart` (10): JSON, paid flow (order ref as account id,
  verify body), product missing, cancelled / pending / Play missing / Google error, server
  pending / invalid / unreachable / off, recover, "already owned", the checkout button → paid,
  product missing dialog, small phone / large font / landscape.
- **832 tests, all passing** (responsive audit included). `flutter analyze`: no issues.
- Debug APK checked with `aapt`: package `lms.itacademypro.com`, label "LMS ITACADEMY PRO",
  `com.android.vending.BILLING`. A real Play purchase needs the app + products in Play Console.

## Home footer: logo + about line + CEO (14 Dec 2026) · app only

Asked: the footer should look like the website footer's first column, with the logo and the CEO
line. Only Flutter changed; no Laravel / API change.

- `views/public/home_view.dart` – `SocialFooter` (now stateful), left aligned like the website:
  line, **logo** (`AppLogo`), the website's about line ("Empowering learners worldwide with expert
  led courses in technology, business, and beyond."), the social icons (below), then a line and
  the **CEO line** centred: "`designation`: `name`" (designation empty → "CEO"), the name in blue;
  tap → About page (website: `about#leadership`). Name + designation come from
  `GET /v1/pages/about` → `leadership` (admin > About Page), loaded once per app run (tried again
  after an error). No name, or the About leadership block turned off by the admin (the API then
  sends no leadership) = no CEO line. "Follow us" label removed (the website has none).
- `test/home_social_footer_test.dart` – now also checks the logo, the about line, "CEO: name",
  tap on the name → About, CEO under the icons on the home page (3 tests).
- **822 tests, all passing** (responsive audit included). `flutter analyze`: no issues.

## Home footer: social icons (14 Dec 2026) · app only

Only Flutter changed; no Laravel / API change (the links already come from
`GET /v1/app/settings` → `social`). Version stays 1.0.13+14 (no new APK yet).

- New package `font_awesome_flutter` (brand icons; Material Icons has no Instagram / YouTube /
  LinkedIn).
- `views/public/home_view.dart` – new `SocialFooter` at the end of the **Home (F03)** list, under
  "What Our Students Say": a thin line, "Follow us" and the website footer's icons in the same
  order (`frontend/lms/partials/footer.blade.php`): Facebook (blue), Instagram (gradient),
  YouTube (red), LinkedIn (blue). A tap opens the link outside the app (`openLink`). An icon whose
  link the admin left empty is hidden; no links = no footer. X / Twitter is not shown (the website
  footer does not show it either). Home page only.
- New `test/home_social_footer_test.dart` (3 tests): only filled links, website order, no links →
  nothing, the home page ends with the footer under the reviews.
- **822 tests, all passing** (responsive audit included). `flutter analyze`: no issues.

---

## UI: voucher list + student dashboard cards (14 Dec 2026) · app only

Only Flutter changed; no Laravel / API change. Version stays 1.0.13+14 (no new APK yet).

- `views/public/voucher_views.dart` – **Vendor vouchers (F12)**: `_VoucherTile` redesigned. The
  ticket icon box is gone; a thin strip in the vendor colour on the left, the exam name, soft
  tags under it (`_VoucherTag`: exam code, "Save X%", "Only N left" when 5 or fewer, "Sold out" /
  "Not available"), price + old price on the right. Sold-out / unavailable vouchers are greyed.
- `views/student/account_views.dart` – **Student Dashboard (S01)**: the 4 top cards (enrolled,
  active, completed, instructors) no longer have icons. New `_DashStat`: soft gradient tint of
  the card colour (no accent line), the number counts up smoothly (0.9 s) when the dashboard
  opens, label under it. `StatCard` itself is unchanged (other screens still use it).
  The 6 shortcut cards under "Continue learning" (live classes, certificates, wishlist,
  vouchers, trainings, support) no longer have icons either: title + one line.
- `test/api_phase3_public_test.dart` – "Only 5 left" now also shows on the list tile, so the test
  looks for it inside the details sheet.
- **819 tests, all passing** (responsive audit included). `flutter analyze`: no issues.
  Checked on the emulator (dashboard, local server).

---

## Server only: APP_URL route (14 Dec 2026) · no app change

A Laravel-only helper, `GET /api/v1/system/app-url` (secret key), sets `APP_URL` in the live
`.env` (SEO: domain instead of the IP). The app does not call it; no Flutter file changed, the
version stays 1.0.13+14. Laravel side: `lms/completed/work-done-mobile-api.md`.

---

## API Phase 7 – Notifications + full flow + live build · ✅ Done (10 Dec 2026) · v1.0.13+14

In-app notifications now come from the server for students and instructors. Laravel side:
`lms/completed/work-done-mobile-api.md` → Phase 7.

### Laravel endpoints used
`notifications` (`?page`, 20 a page, newest first) and `notifications/summary` (`?after` = last id
seen on this phone → the badge).

### How "unread" works
The server table has no read mark (and the database is not changed), so the phone keeps the
last id seen, per user (`LocalStore.notificationsSeen`). Newer ones are unread. On a new phone the
website's rule counts: anything less than 7 days old. Opening the list marks everything seen;
what was new stays highlighted on that screen.

### Files
- New `models/notification_models.dart` – `AppNotification`, `NotificationsPage`,
  `NotificationSummary`.
- New `data/repositories/notification_repository.dart`.
- `controllers/notification_controller.dart` – no static data: the badge loads after login and
  when the app comes back to the front; `load()`, `markAllSeen()`, `isNew()`. Two refreshes at
  once share one call.
- `core/storage/local_store.dart` – last seen notification id per user.
- `core/network/api_endpoints.dart` – Phase 7 addresses.
- `views/public/notifications_settings_views.dart` – **Notifications (F22 / I11)**: server list
  (paged, pull to refresh), icons per kind (course, rejected, account, certificate, booking,
  training, voucher…), "time ago"; a guest sees "Log in".
- Removed the demo `NotificationModel` and `StaticData.notifications` /
  `instructorNotifications`.

### Tests
- New `test/helpers/fake_notification_api.dart` and `test/api_phase7_notifications_test.dart`
  (5 tests: list paging, summary with / without `after`, badge → open → seen and saved on the
  phone, "new" rule, the screen).
- **819 tests, all passing.** `flutter analyze`: no issues.

### Live build
- `flutter build apk --release --target-platform android-arm,android-arm64 --obfuscate
  --split-debug-info=build/symbols/v1.0.13 --dart-define=API_BASE_URL=https://lms.itacademypro.com`
- Copied to `Desktop\LMS APPLICATION\IT-Academy-LMS-v1.0.13.apk`.
- Phases 5.3, 6 and 7 work on the live server only after the Laravel code (branch `lms_changes`)
  is deployed there.

---

## API Phase 6 – Instructor panel · ✅ Done (10 Dec 2026) · v1.0.12+13

The whole instructor panel now uses the server; no static demo data is left in it. The
website was not changed. Laravel side: `lms/completed/work-done-mobile-api.md` → Phase 6.

### Laravel endpoints used (`/api/v1/instructor/...`)
`dashboard`, `course-form`, `courses` (+ `/{id}`, `/{id}/status`, `/{id}/duplicate`,
`/{id}/curriculum`, `/{id}/sections`, `/{id}/sections/sort`), `sections/{id}` (+ `/lessons`,
`/lessons/sort`), `lessons/{id}` (+ `/quiz`), `quizzes/{id}/questions` (+ `/sort`),
`questions/{id}`, `assessments`, `sales`, `payouts` (+ `/{id}`), `wallets` (+ `/{id}`),
`students`, `messages/start`, `live-classes` (+ `/{id}`, `/{id}/start`), `resume`,
`resume/education` (+ `/{index}`), `about`, `blogs` (+ `/{id}`).

### Files
- New `models/instructor_models.dart` – dashboard, courses, course form + detail, `CourseDraft`,
  curriculum, quiz / questions / results, assessments, sales, payouts, wallets (+ server regex
  check), students, live classes, resume, blogs, route args (`QuizManageArgs`, `LiveFormArgs`,
  `BlogEditorArgs`).
- New `data/repositories/instructor_repository.dart` – every call above; `LessonDraft`.
- `controllers/instructor_controller.dart` – rewritten: no static data. `version` + `changed()`
  reload open screens after a change; background lesson uploads (`LessonUpload`: progress, retry);
  form checks (`checkQuiz`, `validDuration`).
- `core/network/api_client.dart` – `UploadStream` + `v1UploadStream()`: a big video goes up
  **streamed from disk** (not loaded into memory) with progress and a 3 h timeout; `timeout` on
  `multipart` / `v1Upload`.
- `views/widgets/upload_picker.dart` – `pickStream()` for big files (GB sizes).
- `views/widgets/charts.dart` – safe with empty / zero / uneven data.
- New `views/instructor/instructor_widgets.dart` – error text, `runAction`, `PickField`,
  `askText`, `RangeChip`.
- `views/instructor/instructor_dashboard_view.dart` – **Dashboard (I01)** from the server.
- `views/instructor/instructor_course_views.dart`
  - **My Courses (I02)** – paged, status counts, search, filters, duplicate / delete / view.
  - **Course wizard (I03)** – Basic → Media → Curriculum → Publish; saves on steps 1–2, server
    errors under their field, Publish = draft / private / submit for review.
  - **Curriculum (I04)** – sections (add, rename, delete, drag to sort), lessons (video upload in
    the background with progress, documents, move to another section, sort).
  - **Quiz (I05)** – settings, questions (MCQ / fill in the blanks / true-false, sort), results.
  - **Assessments (I06)**.
- `views/instructor/instructor_money_views.dart` – **Sales (I07)** (date range, totals),
  **Earnings (I12)** (balance, pending request + cancel, withdraw to a saved or new wallet, paid
  transaction link), **Wallets (I13)**.
- `views/instructor/instructor_other_views.dart` – **Live classes (I08 / I09)** (tabs, create /
  edit / delete, Start opens Zoom), **Students (I10)** (course filter, search, chat),
  **Resume (I16)** (education + about), **My Blogs (I17)** + editor (admin turned blogs off →
  notice).
- `data/repositories/account_repository.dart` – `startThread(asInstructor:)`; chat from the
  student list uses `instructor/messages/start`.
- `core/routes/app_routes.dart` – wizard (course id), curriculum (`IdTitle`), quiz, live form,
  blog editor take the new args.
- `models/account_models.dart` – `IdTitle.fromJson / orNull / ==`.

### Tests
- New `test/helpers/fake_instructor_api.dart` – fake `/v1/instructor/*` server (same JSON shape).
- New `test/api_phase6_instructor_test.dart` (17 tests): repository + JSON, query strings, the
  streamed multipart video, question bodies, payout bodies, `blogs_off`, `duplicate`.
- `test/instructor_screens_test.dart` – rewritten for server data (every screen, wizard walk,
  curriculum, quiz tabs, withdraw sheet, wallet regex, quiz rules).
- `test/responsive_audit_test.dart` – instructor entries use the new route args.
- **814 tests, all passing.** `flutter analyze`: no issues.

---

## API Phase 5.3 – Student account · ✅ Done (10 Dec 2026) · v1.0.11+12

Profile, photo, password, wishlist, reviews, become an instructor, teachers, live classes,
messages, support tickets, blog like / comment and career apply now use the server. The
website was not changed. Laravel side: `lms/completed/work-done-mobile-api.md` → Phase 5.3.

### Laravel endpoints used (`/api/v1/...`)
`student/profile`, `student/profile/photo`, `student/password`, `student/wishlist` (+ `/{id}`
toggle), `student/reviews`, `student/courses/{id}/review`, `student/reviews/{id}`,
`student/become-instructor`, `student/teachers`, `student/live-classes` (+ `/{id}/join`),
`student/messages` (+ `/contacts`, `/start`, `/{id}`), `student/tickets` (+ `/{id}`,
`/{id}/reply`), `blogs/{id}/like`, `blogs/{id}/comments`, `blogs/comments/{id}`,
`careers/{id}/apply` (Phase 3 endpoint, now used). Paying a live class:
`checkout/start` `type=live_class` (online only).

### Files
- New `models/account_models.dart` – reviews, teachers, live classes, chats, tickets,
  instructor application, `ProfileDraft` (safe JSON defaults).
- New `data/repositories/account_repository.dart` – every call above.
- `models/checkout_models.dart` – `CheckoutRequest.liveClass`.
- `core/network/api_endpoints.dart` – Phase 5.3 addresses.
- `controllers/catalog_controller.dart` – the wishlist heart is on the server for a logged-in
  student (turns at once, turns back on an error).
- `views/student/account_views.dart`
  - **Profile Settings (S15 / I15)** – real form: name, phone, website, Facebook, X,
    LinkedIn, skills (chips, max 20), biography; server errors under their field; the
    cleaned links come back. **Photo** button (jpg / png / webp, 3 MB). **Password** tab
    (current / new / confirm; other phones are logged out). An instructor sees photo +
    password only (instructor profile: Phase 6).
  - **Become an Instructor (S16)** – closed / pending / last one rejected / form (phone,
    about you, CV or certificate upload) → pending.
- `views/student/learning_views.dart`
  - **Live Classes (S07)** – server list, "N upcoming classes", Join Class (meeting link),
    Complete Payment / Enroll (checkout), Class Ended.
  - **Wishlist (S10)** – server list (paged), add to cart, remove (reloads).
  - **My Reviews (S18)** – every enrolled course: stars + text, Submit / Edit / Delete.
- `views/student/communication_views.dart` – **Teachers (S08)** (filters, search),
  **Messages + Chat (S09)** (threads, new message to an instructor of my courses, pictures /
  videos), **Support (S14)**: tickets, new ticket, ticket chat + reply.
- `views/public/blog_views.dart` – **Blog details**: like / unlike, comment, reply, edit /
  delete my comment; a guest goes to Log In; reloads after logging in.
- `views/public/info_views.dart` – **Careers**: "Apply Now" → form (name, email, phone,
  cover letter, CV pdf / doc / docx 2 MB).
- `data/repositories/public_repository.dart` – `applyCareer()`.

### Bugs fixed
- `setState` returned a Future in 4 places (ticket reply, ticket retry, new-ticket
  categories retry, course details retry) → the app showed a red error after a ticket
  reply. Now plain blocks.

### Tests
- New `test/api_phase5_account_test.dart` (23 tests): repository + JSON for every 5.3 call,
  screens: write / edit / delete a review, no-star message, wishlist remove, profile save +
  password, photo upload, instructor application, live join, ticket reply, chat send, blog
  like + comment, guest blog like → login, career apply.
- `test/helpers/fake_public_api.dart` – `studentAccountResponse` (same shape as
  Account / CommunityController), `fakeTicketId`, `fakeThreadId`.
- Responsive audit: ticket chat with a ticket id, + Chat (server), Chat (new), Blog details
  (student); 7 sizes each, 0 layout errors.
- **786 tests, all passing.** `flutter analyze`: no issues.

---

## Live server address + build v1.0.10 (09 Dec 2026)
- `core/config/app_config.dart` – default `baseUrl` → **`https://lms.itacademypro.com`**
  (was `http://10.0.2.2:8000`). For local work again: change it back, or
  `--dart-define=API_BASE_URL=http://10.0.2.2:8000`.
- `flutter build apk --release --target-platform android-arm,android-arm64 --obfuscate --split-debug-info=build/symbols/v1.0.10`
  → 39.8 MB, `lib/arm64-v8a` + `lib/armeabi-v7a`, all plugins inside (checked in the APK).
  Copied to **Desktop\LMS APPLICATION\IT-Academy-LMS-v1.0.10.apk**.
- The Laravel `/api/v1` code was pushed to `itacademylms` branch `lms_changes`
  (commit `f11038d`) and deployed on the live site the same day (`/api/v1/ping` 200).
- Afterwards the code default went back to `http://10.0.2.2:8000` (local work); the Desktop
  APK keeps the live address. Runs on Android 7.0+ (minSdk 24), 32- and 64-bit ARM phones.
- `flutter analyze` clean, 742 tests pass.

---

## API Phase 5.2 – Student purchases · ✅ Done – waiting for review (09 Dec 2026) · v1.0.10+11

Purchase history, invoice (PDF), My Vouchers + course voucher offers, exam / NCTA bookings,
My Trainings now come from the server. The website was not changed. Laravel side:
`lms/completed/work-done-mobile-api.md` → Phase 5.2.

### Laravel endpoints used (`/api/v1/...`)
`student/purchases` (page), `student/invoices/{id}`, `student/vouchers`,
`student/exam-bookings` (+ `/{booking_no}`), `student/ncta-bookings/{booking_no}`,
`student/trainings`. From Phase 4: `courses/{id}/voucher-request` (Request Voucher /
Request again) and `checkout/start` with `voucher_offer` / `exam_booking` /
`ncta_booking` (the Pay buttons open the normal checkout + payment page).

### New packages
`pdf` (draws the invoice PDF in the app) and `printing` (Share + Print). Download uses
`file_picker`'s **Save** dialog (already in the app): the student picks the folder
(Android: Downloads / any folder; iOS: Files). The server has no PDF library, and adding
one would change the website's `composer.json`, so the PDF is made in the app.

### Files
- `core/network/api_endpoints.dart` – Phase 5.2 addresses.
- New `models/purchase_models.dart` – `PurchaseRow`, `InvoiceItem`, `InvoiceData`
  (+ `fileName`), `MyVoucher`, `VoucherOfferCard`, `VouchersData`, `BookingRef`
  (+ `checkoutType`), `BookingRow`, `BookingsData`, `BookingBox`, `BookingDetail`,
  `TrainingTeacher`, `MyTraining` (safe JSON defaults).
- New `data/repositories/purchase_repository.dart` – every call above.
- New `core/utils/invoice_pdf.dart` – `InvoicePdf.build()` (A4, website invoice layout:
  logo + company, INVOICE no + PAID, billed to + dates + method, items table, subtotal /
  coupon discount / tax / grand total, transaction id; Poppins font), `download()`,
  `share()`, `print()`; test hook `debugOutput`.
- `views/student/purchase_views.dart` – rewritten on the server:
  - **Purchase History (S11)** – paged; paid orders (thumbnail / icon, date, method,
    amount, invoice no) → Invoice; offline payments with Pending / Rejected badge and the
    website's message.
  - **Invoice (S11)** – the invoice sheet; **Download PDF** button, Share + Print in the
    app bar.
  - **My Vouchers (S12)** – course voucher offers (% off, offer / old price, state:
    request / waiting / approved → **Pay** / rejected + admin note → **Request again** /
    voucher received) and my vouchers (code + copy, quantity, discount, Active / Used,
    details sheet). Reloads after a request or a payment.
  - **My Exam Bookings (S13)** – exam bookings (paged, "Show more") + NCTA bookings,
    status labels from the admin's texts, "not paid yet" hint; **Booking details** – the
    website's rows, status box (before-exam instructions / review / unpaid / cancelled +
    reason), **Complete Payment** / **Pay now** when unpaid, "Need help?" → Contact.
- `views/student/learning_views.dart` – **My Trainings (S06)** on the server: schedule
  chips, request no, bought with, payment badge, 4 steps, teacher (photo, email, assigned
  on) or "Not assigned yet" + note, cancelled message.
- `core/routes/app_routes.dart` – `invoice` takes the invoice id (`int`),
  `bookingDetails` takes a `BookingRef`.
- Removed the demo data / models these screens used (`StaticData.payments`, `bookings`,
  `userVouchers`, `trainings`; `PaymentModel`, `ExamBooking`, `UserVoucher`,
  `TrainingRequest`). The "Coming soon in the app" Pay snacks of these screens are gone.
- `AppConfig.appVersion` → 1.0.10, `pubspec.yaml` → 1.0.10+11.

### Tests
- New `test/api_phase5_purchases_test.dart` (16 tests): purchases JSON, invoice (coupon,
  totals, file name), someone else's invoice 404, vouchers + offer states, bookings + NCTA,
  booking details, trainings, bad JSON defaults, **the PDF is a real `%PDF` file**;
  screens: purchases → invoice, Download / Share / Print, request an offer (POST) + pay an
  approved offer (`checkout/start` `voucher_offer`, `request_id`), bookings → details →
  Complete Payment (`exam_booking`, booking no), NCTA in review without Pay, unknown
  booking message, trainings.
- `test/helpers/fake_public_api.dart` – `studentPurchaseResponse` (same shape as
  `PurchaseController`), `fakeInvoiceJson()`, `fakeInvoiceId`, `fakeBookingNo`, `fakeNctaNo`.
- Responsive audit: Purchases, Invoice, My vouchers, Exam bookings, Booking details,
  NCTA booking details (new), Trainings now on the fake server; 7 sizes each, 0 layout
  errors (616 audit runs).
- **742 tests, all passing.** `flutter analyze`: no issues.

---

## Sign up like the website + local server address (09 Dec 2026)

Reported: the app's sign-up form did not have the website's fields. Only Flutter changed;
the Laravel API already took every field (`auth/register` with `instructor=1`,
`description`, `document`), and the website was not touched.

- `core/config/app_config.dart` – default `baseUrl` → `http://10.0.2.2:8000` (Android
  emulator → `php artisan serve` on this PC). For the live APK build with
  `--dart-define=API_BASE_URL=https://lms.itacademypro.com`.
- `views/public/auth_views.dart` – sign up rewritten (F21):
  - **First "Student or Instructor?"** (two cards). The instructor card shows only when
    the admin takes instructor applications (`become_instructor` setting); otherwise the
    student form opens at once. A Student / Instructor switch at the top of the form.
  - **One form like the website's "Create Account":** full name, username, email with
    **Send OTP** (60 s wait, Resend) → verification code field, password (eye),
    phone **+92 3XX XXXXXXX** (required, sent as `+923001234567` like the website),
    instructor: **About you + CV (PDF / DOC / DOCX, 5 MB)**, **Terms & Conditions /
    Privacy Policy** checkbox (links open the policy pages), **picture code** (5
    characters, tap for a new one). The website's own messages (`SignupRules`, copied
    from its `common.js`).
  - Create Account: verify code → register. Student = logged in. Instructor = "Application
    sent" dialog → Log in screen (no token until the admin approves). Server 422 errors
    under their field; a failed try draws a new picture code.
  - The old 2-step OTP / password screens (`OtpView`, route `/otp`) are gone.
- `data/repositories/auth_repository.dart` – `SignupDraft` carries every field;
  `register()` sends multipart with the CV for an instructor. `logout()` is a real
  `Future<void>`: before, an offline logout threw from `catchError` (found by the tests).
- `controllers/auth_controller.dart` – `register(draft)`.
- `core/routes/app_routes.dart` – `signup` takes `'student'` / `'instructor'`;
  "Become an Instructor → Apply Now" (guest) opens the instructor form.
- Not in the app: Google **reCAPTCHA** (a website-only widget). The API protects sign-up
  with rate limits instead (Phase 2).

### Tests
- New `test/signup_flow_test.dart` (7): website rules, role choice + switch, empty form
  messages, student flow (OTP → verify → register body, `+92` phone, logged in),
  instructor flow (multipart with about + CV, no login, dialog → login), instructor
  without CV, server 422 under the username + new picture code.
- Responsive audit: + Signup student / instructor (7 sizes); OTP screen removed.
- **719 tests, all passing.** `flutter analyze`: no issues. Checked on the emulator too.

---

## API Phase 5.1 – Student learning · ✅ Done – waiting for review (09 Dec 2026) · v1.0.9+10

Phase 5 (student panel) comes in 3 parts: **5.1 learning** (this one), 5.2 purchases
(payments / invoice, vouchers + offers, exam / NCTA bookings, trainings), 5.3 account
(profile, wishlist, reviews, live classes, messages, tickets, become instructor, blog
like / comment). Laravel side: `lms/completed/work-done-mobile-api.md` → Phase 5.1.

### Laravel endpoints used (`/api/v1/...`)
`student/dashboard`, `student/courses` (search, category, sort, page),
`student/courses/{id}/player?lesson_id=`, `lessons/{id}/stream` (signed 6 h video link
from the player data), `student/lessons/{id}/progress` (every 5 s while playing),
`student/lessons/{id}/complete` (toggle), `student/quizzes/{id}` (+ `/submit`,
`/results/{submission}`), `student/certificates`, `student/courses/{id}/certificate-request`.

### New package
`video_player` (lesson videos). Platforms without a video plugin (Windows, Linux) show an
"Open video" button that opens the signed link in the browser.

### Files
- `core/network/api_endpoints.dart` – Phase 5.1 addresses.
- New `core/utils/open_link.dart` – opens a file / certificate / video link outside the app.
- New `models/learning_models.dart` – `CourseRef`, `MyCourse`, `StudentDashboard`,
  `FileLink`, `LessonRow`, `CourseModule`, `LessonDetail`, `PlayerWatermark`,
  `CertificateState`, `PlayerData`, `LessonProgress`, `QuizQuestion`, `QuizAttempt`,
  `QuizData`, `ResultQuestion`, `QuizResult`, `MyCertificate`, `CertificateRequestItem`,
  `CertificatesData` (all with safe JSON defaults).
- New `data/repositories/learning_repository.dart` – every call above.
- New `views/student/lesson_video.dart` – `LessonVideo`: signed stream, resumes where the
  student stopped, sends the position every 5 s (the server completes the lesson at the
  end), speed menu, back 10 s, moving name / email watermark (admin player setting).
- `views/student/player_quiz_views.dart` – rewritten on the server:
  - **Course player (S03)** – `PlayerArgs(courseId, lessonId:)`; video or lock box (drip),
    Previous / Mark as complete / Next (Next locked by drip), tabs Overview (summary,
    "what you'll learn", notes), Resources (lesson files, dumps, other lessons' files),
    Assessment (lesson quiz), Certificate (100 % + quizzes passed → request / status /
    view); curriculum drawer with ticks, locks, durations, quiz / file counts. Landscape:
    video left, tabs right.
  - **Quiz (S04)** – intro (questions, time, marks, attempts left, earlier attempts →
    their results), questions with timer (MCQ one / many, fill in the blanks, true / false),
    "answer every question" check, auto-submit at time up, result with right answers.
- `views/student/learning_views.dart` – **My Courses (S02)** from the server (search,
  category, paging, progress, expiry, certificate), `MyCourseCard` → player;
  **Certificates (S05)**: certificates + requests.
- `views/student/account_views.dart` – **Student Dashboard (S01)** from the server.
- `views/public/course_details_view.dart` – enrolled course: "Continue learning" → player.

### Tests
- New `test/api_phase5_learning_test.dart` (18 tests): dashboard, my courses query,
  player (drip lock, current lesson, files, stream link, `lesson_id`), not enrolled 403,
  progress body, mark as complete + locked 403, quiz (all 4 types), submit body (answers by
  question id), old result, certificates + request, bad JSON defaults; screens: dashboard,
  my courses, certificates, player (locked Next, "Open video", mark as complete), not
  enrolled message, quiz from start to "Passed" (also the "answer every question" stop).
- `test/helpers/fake_public_api.dart` – Phase 5.1 fake answers (`studentLearningResponse`,
  same shape as `LearningController`); `fakePublicApi(bodies:)` keeps request bodies.
- Responsive audit: + Player (server), text lesson, locked lesson, not enrolled, Quiz
  (server). Player: every tab + curriculum drawer; Quiz: old attempt result → back →
  retake → all 4 question types. 7 sizes each, 0 layout errors.
- **705 tests, all passing.** `flutter analyze`: no issues.

---

## API Phase 4 – Cart / Checkout / Bookings · ✅ Done (09 Dec 2026) · v1.0.9+10

Laravel side: `lms/completed/work-done-mobile-api.md` → Phase 4.
Payment uses the website's own gateways (whatever is active in admin > Payment settings):
the app makes the order, then opens the website's `/payment` page in a WebView through a
one-time link (15 min). Offline payment: the receipt is uploaded from the app. Guest
checkout follows the admin setting (off = the app asks to log in).

### Laravel endpoints used (`/api/v1/...`)
`cart` (GET), `cart/guest`, `cart/{course_id}` (POST / DELETE), `courses/{id}/enroll-free`,
`courses/{id}/voucher-request`, `vouchers/{id}/checkout`, `checkout/training-options`,
`checkout/start`, `checkout/guest`, `checkout/orders/{ref}` (+ `/pay`, `/offline`),
`exam-booking` (POST, multipart), `ncta` (POST, multipart); WebView: `checkout/web/{token}`.

### New packages
`webview_flutter` + `webview_flutter_android` (payment page), `file_picker` (documents,
receipts), `url_launcher` (payment in the browser on desktop / web). Android manifest:
`<queries>` entry for https links. On Windows, Flutter needs **Developer Mode** on
(symlinks) to build with these plugins.

### Files
- `core/network/api_client.dart` – `UploadFile(name, bytes)`; `multipart` / `v1Upload`
  send files from memory (`uploads:`).
- `core/network/api_endpoints.dart` – Phase 4 addresses.
- `core/storage/local_store.dart` – guest cart (`guest_cart_ids`).
- New `models/checkout_models.dart` – `CheckoutTraining`, `CartLine`, `CartData`,
  `OrderItem`, `PayMethod`, `OrderData`, `PayLink` (`isDone`: return link / done pages /
  cancel pages, gateway pages ignored), `CheckoutResult`, `VoucherCheckout`,
  `TrainingOptions`, `CheckoutRequest` (cart / voucher / training / booking / voucher offer).
- New `data/repositories/checkout_repository.dart` – every call above.
- `controllers/cart_controller.dart` – rewritten: the cart lives on the server (student) or
  on the phone (guest, totals from `cart/guest`); coupon, trainings, gift; after login the
  guest cart moves into the account (like the website). Notifies safely outside a build.
- `controllers/auth_controller.dart` – `useToken()` (guest checkout / booking returns a token).
- `controllers/exam_booking_controller.dart` – real form fields, documents, agree, server
  errors per field (jumps to the first step with an error), `submit()`.
- New `views/widgets/upload_picker.dart` – picks a file, checks type and size.
- New `views/public/payment_web_view.dart` – `PaymentFlow.pay()` (WebView on Android / iOS,
  browser + "I have finished" elsewhere), then reads the order status from the server.
- `views/public/cart_checkout_views.dart` – rewritten: Cart (F18) from the server (coupon,
  training ticks, totals, gift, suggestions), Checkout (F19: guest details, gift fields,
  voucher trainings, payment method, offline bank info + receipt), Payment result (F20:
  paid / pending / failed).
- `views/public/course_details_view.dart` + `views/widgets/course_card.dart` – Add to cart,
  Buy now, Enroll free, Gift on the server.
- `views/public/training_view.dart` – training enrolment: batch, 1-on-1 start / end date,
  time and time zone from the server → checkout.
- `views/public/voucher_views.dart` – Buy now → voucher checkout (quantity, trainings).
- `views/public/exam_booking_view.dart` – the 6 steps send the real booking (exam name,
  personal details, documents, terms) → payment.
- `views/public/info_views.dart` – NCTA (F16): real booking form (country + university from
  the server list, NCTA list from admin, CNIC + approval upload) → payment.
- `views/student/purchase_views.dart`, `learning_views.dart` – old in-panel "Pay" buttons
  say "Coming soon in the app" until Phase 5; the demo Gift screen is gone (Gift = checkout).
- `views/widgets/common_widgets.dart` – `EmptyState` scrolls on short screens.
- `models/app_settings_model.dart` – the default `website` is now `AppConfig.baseUrl`, so the
  server address is set in ONE place: `core/config/app_config.dart` (`baseUrl`).
  `AppConfig.appVersion` → 1.0.9.

### Tests
- New `test/api_phase4_checkout_test.dart` (cart, coupon error, order, pay link done /
  cancel detection, NCTA guest token, exam booking `email_exists`).
- `test/helpers/fake_public_api.dart` – fake cart / checkout answers, NCTA list.
- Responsive audit: + Cart (student), Checkout gift, Payment pending (7 sizes each).
- **631 tests, all passing.** `flutter analyze`: no issues.

---

## API Phase 3 – Public data · ✅ Done (08–09 Dec 2026) · v1.0.8+9

Laravel side: `lms/completed/work-done-mobile-api.md` → Phase 3.
No login needed; with a token the server adds "in wishlist" / "enrolled" / "liked".

### Laravel endpoints used (`/api/v1/...`)
`home`, `categories`, `courses` (+ `filters`, `suggestions`, `{slug}`, `{slug}/reviews`),
`instructors` (+ `top`, `{id}`, `{id}/courses`), `blogs` (+ `categories`, `{slug}`),
`vouchers` (+ `{id}`), `exam-booking` (+ `slots`, `price`), `pages/about`, `pages/faq`,
`pages/policy/{privacy|terms|refund|cookie}`, `pages/contact`, `pages/ncta`, `careers`
(+ `{id}`), `help-center` (+ `articles/{id}`), `certificates/verify`, POST `contact`,
POST `newsletter`.

### Part 1 – catalog (08 Dec)
- New `data/repositories/catalog_repository.dart` – home (+ "Popular Courses"), categories,
  course list with `CourseQuery` (search, categories[], price, level, language, rating,
  sort), filters, search suggestions, course details, reviews.
- `models/catalog_models.dart` – `Paged`, `HomeData`, `SiteStats`, `Testimonial`,
  `LatestNews`, `CourseFilters`, `CourseDetails`, `TrainingFormatInfo` (+ `courseFee`),
  `BatchInfo`, `ScheduleChoice`, `InstructorBrief`, `VoucherOffer`.
- `models/course_model.dart` – `CourseModel.fromJson`, `CategoryModel.fromJson`.
- `models/json.dart` – `J` safe JSON readers (wrong / missing value = default, no crash).
- `core/utils/html_text.dart` – `htmlToText()` (editor HTML → text for `Text`).
- `controllers/catalog_controller.dart` – course list from the server, filters, paging,
  `remember()` (cards seen, for the wishlist / cart until those phases).
- Screens on the server: Home (F03), Search (F04), Categories (F05), Course List +
  Filter sheet (F06), Course Details (F07).

### Part 2 – the other public pages (09 Dec)
- New `data/repositories/public_repository.dart` – every call listed above except the
  catalog ones.
- New `models/info_models.dart` – `AboutData`, `Leadership`, `ContactPageData`,
  `OfficeLocation`, `Affiliation`, `PolicyPage` (+ `slugFor()`), `HelpGroup`,
  `HelpArticle`, `NctaPageData`, `CertificateCheck`, `ExamBookingInfo` (+ `label()`,
  `isOpen()`), `ExamCenter`, `ExamDocument`, `ExamSlot`.
- `models/content_models.dart` – `InstructorModel.fromJson`, `EducationModel.fromJson`,
  new `InstructorProfile`, `ProfileReview`; `BlogModel.fromJson` (+ slug, author photo,
  comments, read minutes), new `BlogDetails`, `BlogCategory`; `CommentModel.fromJson`
  (+ photo); `JobModel.fromJson` (+ id, hours, vacancies, salary, deadline), new `JobDetails`.
- `models/commerce_models.dart` – `VendorModel.fromJson` (+ image), new `VendorDetails`,
  `VideoResource`; `VoucherModel.fromJson` (+ price texts, save %, available, sold out,
  stock, max quantity, expiry, training count, `canBuy`).
- `views/widgets/async_views.dart` – new `PagedList<T>`: first page with spinner / error /
  empty, next page on scroll, pull-to-refresh, optional header.
- Screens on the server:
  - **Instructors** (F10) – list with search and paging; **profile** – photo, rating,
    counters, about, skills, education, courses ("Show more courses"), latest reviews.
    **Become an Instructor** (F09) – "Our top instructors" row.
  - **Blog** (F13) – categories with counts, search, paging; **details** – content,
    gallery, keywords, comments with replies, related posts. Like / comment ask to log in
    and say "coming soon" (student phase).
  - **Exam Vouchers** (F11) – vendors with logos; **vendor page** (F12) – exam / learning /
    bundle groups, sold out, stock, quantity limit, about, skills, exam details,
    objectives, career path, YouTube resources. "Buy Now" still opens the demo checkout.
  - **Exam Booking** (F14) – centers, exam types per center, courses + exam price check,
    countries with dial codes, universities per country, the admin's optional fields and
    texts, documents, open days in the calendar, free time slots per day, fee. Uploading
    and paying = Phase 4 (still the demo checkout).
  - **Training Formats** (F08) – the course's real formats: prices, features, 1-on-1
    hours + schedules, Public Batch dates with seats / full, "Add the video course" fee.
  - **Certificate verification** (F15) – real check by certificate number.
  - **About, Contact (form sends; field errors), Careers + job details, FAQ, Help Center
    (+ article page, search), NCTA (page text + fee), Legal (4 policies)** (F16).
  - **Newsletter** box on the guest Account tab sends to the server.
- `controllers/exam_booking_controller.dart` – server choices, slots and price loading.
- Fixes: Home category tiles no longer overflow (4 px) on large fonts; Help Center
  groups open when a search matches.
- Version 1.0.7+8 → **1.0.8+9**.

### Checks
- New `test/api_phase3_public_test.dart` (19 tests: JSON, repositories, every screen);
  `test/helpers/fake_public_api.dart` serves all Phase 3 addresses (+ `fakeValidation()`).
  `test/api_phase3_catalog_test.dart` fixed (level expectation, scroll to "Related Courses").
- `flutter analyze` – no issues · `flutter test` – **622 passed** (responsive audit
  opens every screen on 7 sizes with the fake server).
- Live: the repositories read every Phase 3 address from the local Laravel test server
  (home, 17 instructors, 7 blogs, 8 vendors, exam booking, 4 policies, contact page,
  NCTA, certificate valid + 404, course training formats).

### Not in this phase
- Applying for a job and the instructor application need a file picker (CV): the job
  sheet points to the website for now.
- Opening links (social, YouTube, maps) needs `url_launcher`: a tap shows the address.
- Buying (vouchers, trainings, exam booking, NCTA) = Phase 4; blog like / comment = Phase 5.

---

## API Phase 2 – Auth · ✅ Done (08 Dec 2026) · v1.0.7+8

Laravel side: `lms/completed/work-done-mobile-api.md` → Phase 2.

### Laravel endpoints used (`/api/v1/auth/...`)
`check`, `otp/send`, `otp/verify`, `register`, `login`, `forgot-password`,
`reset-password`, `me`, `logout`, `delete-account`. Errors carry a `code`
(`wrong_credentials`, `admin_account`, `application_pending`, `application_rejected`,
`account_inactive`, `otp_invalid`, `otp_cooldown`, `email_taken`, `too_many_requests`).

### Flutter
- New `data/repositories/auth_repository.dart` – every auth call, `SignupDraft`
  (sign-up form → OTP screen), `parseResetLink()` (token + email from the email link).
- `controllers/auth_controller.dart` – real login / register / logout / delete account /
  `restore()` / `refresh()`, `busy` flag. Token + user JSON kept on the phone
  (`LocalStore`), so the app opens logged in, also offline. A 401 from the server logs
  out. `logout()` ends the session on the phone at once and removes the server token in
  the background. `loginAs()` (demo users) is now **tests only**.
- `models/user_model.dart` – `UserModel.fromJson`, `username`, `hasPhoto`,
  `applicationStatus`, `roleFrom()`.
- `core/network/api_client.dart` – `ApiException.code`; test hook `httpClient`
  (MockClient).
- `core/storage/local_store.dart` – `userJson` / `saveUserJson`.
- `core/app_bootstrap.dart` – splash also restores the saved login.
- `core/network/api_endpoints.dart` – auth paths; the unused old `/api` paths removed.
- `views/widgets/common_widgets.dart` – `LabeledField(errorText:)` (server field errors).
- `views/public/auth_views.dart` (F20, F21) – rewritten on the API:
  - **Log In**: field errors, spinner, dialogs for admin accounts and pending / rejected
    instructor applications. "Demo login" box and "Remember me" removed (the app always
    remembers). Google / Facebook buttons only when the admin turned them on (they say
    "coming soon": in-app social login needs the store app's SDK keys); Apple button removed.
  - **Sign Up**: name, **username** (required, like the website; checked for "taken"),
    email, phone (optional) → code emailed.
  - **OTP**: verify with the server, resend after 60 s, then password + confirm + terms →
    account. A student is logged in at once.
  - **Forgot password**: the website's reset link is emailed.
  - **Reset password**: paste the link from the email (email is filled from it), new
    password → saved; the user logs in again.
- `core/routes/app_routes.dart` – OTP takes a `SignupDraft`, Reset takes the email.
- `views/public/notifications_settings_views.dart` (F23) – **Delete account** asks for
  the password and calls the server; app version from `AppConfig`.

### Checks
- New `test/api_phase2_auth_test.dart` (user JSON, reset link, login / logout / wrong
  password / admin / restore / expired token, with a fake server). `test/api_config_test.dart`
  updated for the v1 paths.
- `flutter analyze` – no issues · `flutter test` – **588 passed**.
- Live: the Flutter code ran sign-up (code read from the server log) → verify → register →
  me → logout → login → delete account against the local Laravel test server.

### Not in this phase
- Register **as instructor** from the app (needs a file picker for the CV) – the API
  supports it (`instructor=1` + `document`); the screen comes with the profile /
  "Become an instructor" work (Phase 5).

---

## API Phase 1 – Foundation · ✅ Done (08 Dec 2026)

Backend for the app is a NEW API under `/api/v1` (Laravel side record:
`lms/completed/work-done-mobile-api.md`). No database changes; existing Laravel
code is not changed (only new files + one `require` line in `routes/api.php`).
Answers: `{success, message, data, meta}`; errors `{success: false, message, errors}`.

### Laravel endpoints used
- `GET /api/v1/ping` – server reachable?
- `GET /api/v1/app/settings` – app name, logos, currency, contact, social links,
  feature flags, active payment methods, languages (secrets never sent).

### Flutter
- `pubspec.yaml` – added `shared_preferences`; version 1.0.5+6 → **1.0.6+7**.
- New `core/storage/local_store.dart` – `LocalStore`: login token, "onboarding seen",
  cached settings JSON (survive an app restart).
- `core/network/api_client.dart`
  - token is saved / restored through `LocalStore` (`setToken`, `restoreToken`).
  - new `put`, `delete`, `multipart` (file upload) calls.
  - new `ApiResponse` (`message`, `data`, `map`, `list`, pagination `meta` / `hasMore`)
    and `v1Get / v1Post / v1Put / v1Delete / v1Upload`.
  - `ApiException` now keeps 422 field errors (`e.field('email')`) and `isNetwork`.
  - 401 on a logged-in call → `onUnauthorized` callback (Phase 2 logs the user out).
  - 429 message "Too many requests…".
- `core/network/api_endpoints.dart` – new `/v1` section (`ping`, `appSettings`); old `/api`
  paths kept only for reference.
- New `core/config/app_config.dart` → `appVersion` (shown on the splash screen).
- New `core/app_bootstrap.dart` – `AppBootstrap.run()`: open the local store, restore the
  token, restore "onboarding seen", load app settings. Never throws.
- New `models/app_settings_model.dart` – `AppSettings.fromJson` with defaults for every
  field; `money()` formats prices like the website (`left`, `left-space`, `right`, `right-space`).
- New `data/repositories/app_repository.dart` – first repository (only repositories call
  the API; controllers use repositories).
- New `controllers/app_settings_controller.dart` – shows the cached copy at once, then
  the fresh copy from the server (works offline).
- New `views/widgets/async_views.dart` – `LoadingView`, `ErrorView` (offline / error +
  "Try again"), `ApiLoader<T>` (loading → error / empty / data, pull-to-refresh),
  `LoadStatus` enum. Used by the next phases.
- `views/public/splash_view.dart` (F01) – runs `AppBootstrap` while the logo shows
  (minimum 2.2 s still), version from `AppConfig.appVersion`.
- `views/public/onboarding_view.dart` (F02) – "seen" is saved, so onboarding shows only once.
- **Now from the server (was static):**
  - `views/widgets/help_fab.dart` (F24) – WhatsApp, phone + office hours, email; empty
    ones and the AI assistant (when off in admin) are hidden.
  - `views/public/info_views.dart` → Contact Us (F16) – address, phone, email,
    WhatsApp, office hours.

### Checks
- New `test/api_phase1_test.dart` (settings parsing + defaults, money format,
  `ApiResponse`, 422 field errors, `LocalStore`).
- `flutter analyze` – no issues · `flutter test` – **581 passed**.
- Live check: the Flutter `AppRepository` read `ping` + `app/settings` from
  `php artisan serve` (`--dart-define=API_BASE_URL=http://127.0.0.1:8000`).

---

## Phase 4 · Step 1 – API config + client (08 Dec 2026)
- Checked the Laravel API (`itacademylms/routes/api.php`, read only): routes are under
  `/api` (no `v1`), Sanctum is installed, 30 endpoints in `ApiController`.
- New `lib/core/config/app_config.dart` – **`AppConfig.baseUrl`, the one place for the
  server address** (default live `https://lms.itacademypro.com`; can be overridden with
  `--dart-define=API_BASE_URL=...`, e.g. `http://10.0.2.2:8000` for artisan serve + emulator).
  `apiUrl` = baseUrl + `/api`, request timeout 20 s.
- New `lib/core/network/api_endpoints.dart` – every existing Laravel API path as a constant.
- New `lib/core/network/api_client.dart` – `ApiClient.instance.get / post`: JSON headers,
  Sanctum Bearer token, timeout, Laravel error messages → `ApiException` (401 check included).
- `pubspec.yaml` – added `http: ^1.6.0`.
- `android/app/src/main/AndroidManifest.xml` – INTERNET permission (release builds need it).
- `android/app/src/debug/AndroidManifest.xml` – `usesCleartextTraffic` so debug builds can
  reach `http://` artisan serve; release stays https-only.
- New `test/api_config_test.dart`. `flutter analyze` clean, 573 tests pass.
- No screen uses the API yet – all screens still show static data.

---

## Fix: "App not compatible" on install (08 Dec 2026)
- The 18 MB arm64-only APK did not install on the user's phone ("not compatible"); the
  54 MB universal APK had installed. Cause: the phone runs 32-bit Android (armeabi-v7a),
  common on budget phones even with a 64-bit chip.
- New sharing build: `flutter build apk --release --target-platform android-arm,android-arm64 --obfuscate --split-debug-info=build/symbols/v1.0.5`
  → **one 32.3 MB APK** with both `lib/armeabi-v7a` and `lib/arm64-v8a` (checked inside
  the APK); only the emulator part (x86_64) is left out. Same code, version 1.0.5 (code 6).
- Desktop: `IT-Academy-LMS-latest.apk` replaced with this build.
- README "Build" section: this is now the command to use for sharing, with the warning.

---

## Optimized build v1.0.5 (08 Dec 2026)
- Why the APK was 54 MB: images + fonts are only ~1.4 MB; the rest is the Flutter engine
  and app code for 3 processor types (arm64, arm32, x86_64) packed into one file.
- New build: `flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols/v1.0.5`
  → one APK per processor, Dart code obfuscated, debug symbols kept outside the APK.
  - arm64-v8a **18.0 MB** (was 53.8 MB) · armeabi-v7a 15.7 MB · x86_64 19.3 MB (emulator).
- Same code and version as v1.0.5 (no app changes). Split APKs get version code
  1000 × ABI + 6, so they install as an update over the earlier universal APK.
- Desktop: old `IT-Academy-LMS-v1.0.5.apk` (54 MB) deleted; now
  `IT-Academy-LMS-v1.0.5.apk` (arm64, 18 MB – share this) and
  `IT-Academy-LMS-v1.0.5-old-phones.apk` (armeabi-v7a, 15.7 MB).
- README "Build" section: optimized command, which APK is for which phone, symbols note.
- Later the same day: Desktop file renamed to **`IT-Academy-LMS-latest.apk`** (arm64, 18 MB);
  the v1.0.5 and old-phones copies are no longer on the Desktop.

---

## Reviews scroll bar + build v1.0.5 (08 Dec 2026)
- `home_view.dart` – "What Our Students Say": always-visible horizontal scroll bar under
  the review cards (`RawScrollbar`, blue thumb on light-blue track, 5 px, draggable), so it
  is clear the row scrolls. Row height 168 → 186 (18 px for the bar); `_reviewsScroll`
  controller, disposed in `dispose()`.
- Checked with screenshots at 360 and 360 + font 1.3×, before and after scrolling. 571 tests pass.
- `pubspec.yaml` 1.0.4+5 → **1.0.5+6**. APK on the Desktop as `IT-Academy-LMS-v1.0.5.apk` (v1.0.4 file removed).

---

## Featured Courses carousel + build v1.0.4 (08 Dec 2026)
- `widgets/course_card.dart` – new `CourseCarousel`: **2 full cards per phone screen**
  (3 on a tablet ≥ 600 px), white round **‹ › arrow buttons** on the middle of the
  thumbnail move one card back / forward. "Previous" is hidden on the first card,
  "Next" on the last. After a swipe the row snaps to the nearest card.
- `CourseCard` made fit a narrow (2-per-screen) card: rating row scales down a little,
  "lessons / hours" can go to two lines, texts ellipsize instead of overflowing.
- `home_view.dart` – Featured Courses uses `CourseCarousel` (was one wide card + peek).
- New `test/home_carousel_test.dart`: card width = half the screen, Next moves exactly
  one card, Previous appears, Next disappears at the end. 571 tests pass.
- Checked with screenshots at 320, 360, 411 and 360 + font 1.3×.
- `pubspec.yaml` 1.0.3+4 → **1.0.4+5**. APK on the Desktop as `IT-Academy-LMS-v1.0.4.apk` (v1.0.3 file removed).

---

## Home hero buttons on one line + build v1.0.3 (08 Dec 2026)
- `home_view.dart` – the three hero buttons are now one row: **Explore** (filled) ·
  **Book Exam** · **NCTA** (was "Explore Courses" + "Book an Exam" row and a full-width
  "NCTA →" button below). Labels shortened so three fit; widths 10 : 12 : 9 by label length.
- New `_heroButton` helper: icon + label in a `FittedBox(scaleDown)`, so on very small
  phones or a large system font the label shrinks a little instead of wrapping or overlapping the icon.
- Checked with screenshots at 320, 360, 411 and 360 + font 1.3×. All 570 tests pass.
- `pubspec.yaml` 1.0.2+3 → **1.0.3+4**. APK on the Desktop as `IT-Academy-LMS-v1.0.3.apk` (v1.0.2 file removed).

---

## Home page responsive + build v1.0.2 (08 Dec 2026)

Reported from screenshots: hero buttons squeezed (icon over text), Featured Courses
cards too wide / not scrollable with the mouse, bottom tab "Exam Booking" on two lines.
These do not throw overflow errors (text wraps silently), so the audit test did not see them.

- `main.dart` – `_DragEverywhere` scroll behaviour: every list can also be dragged with a
  mouse / trackpad (desktop, web, emulator window), not only by touch.
- `home_view.dart`
  - Hero "Explore Courses / Book an Exam": side by side only when both labels fit
    (width checked against the system font size), otherwise one under the other; less padding.
  - Hero headings use `Text.rich` so they follow the phone's font size setting.
  - Featured Courses: card width follows the screen (66 %, 220–250 px), about 1.5 cards
    visible so the row clearly scrolls.
  - Counters (Learners / Instructors / Courses): all three cards same height.
- `widgets/common_widgets.dart` – new `HorizontalCards`: horizontal scroll row as tall as its
  tallest card (no fixed 352 px), used for Featured Courses and Course Details → Related Courses.
- `shell/main_shell.dart` – guest tab label "Exam Booking" → "Exams" (fits one line).
- Checked with screenshots at 320, 360, 411 and 411 + font 1.15×. `flutter analyze` clean, all tests pass.
- `pubspec.yaml` 1.0.1+2 → **1.0.2+3**. APK on the Desktop as `IT-Academy-LMS-v1.0.2.apk` (v1.0.1 file removed).

---

## Responsive fix + build v1.0.1 (08 Dec 2026)

### Check
- New `test/responsive_audit_test.dart`: every route (and every bottom tab of the guest,
  student and instructor shells) on 7 sizes – 320×568, 360×640, 393×851, 360×740 with
  font 1.3×, 320 wide full length, landscape 740×360, tablet 800×1280 – with the real
  Poppins font loaded. Fails on any layout error; writes `build/responsive_report.txt`.
- Before the fix: 17 overflow spots. After: 0. `flutter analyze` clean, 570 tests pass.

### Fixes
- `widgets/common_widgets.dart` – new `AutoGrid`: rows as tall as their tallest card (no fixed aspect ratio).
  Used for Student Dashboard stats (`account_views.dart`), Help Center topics (`info_views.dart`),
  Vouchers vendors (`voucher_views.dart`), "Why teach with us" (`instructor_public_views.dart`).
- `course_details_view.dart` – Training Formats: name + badge wrap, price and note stacked on the right; heading can wrap.
- `learning_views.dart` (My Learning) – "lessons / Expires" line wraps; Rate / Voucher offer / Certificate buttons wrap next to Continue.
- `onboarding_view.dart` – picture size follows screen height (110–230 px), slide scrolls on short / landscape screens.
- `cart_checkout_views.dart` – Payment result fills the screen when there is room, scrolls when not (`_FillOrScroll`).
- `player_quiz_views.dart` – Course Player in landscape: video left, lesson controls and tabs right.
- `auth_views.dart` – Login "Remember me / Forgot password?" and Signup "Already have an account?" wrap.
- `course_card.dart` – `PriceText` wraps old price under the price.
- `blog_views.dart`, `training_view.dart`, `communication_views.dart` – long texts get `Expanded` / `Wrap`.
- `instructor_course_views.dart` – course counter strip grows with the system font size.

### Build
- `pubspec.yaml` version 1.0.0+1 → **1.0.1+2** (installs as an update over 1.0.0).
- APK 53.8 MB on the Desktop as `IT-Academy-LMS-v1.0.1.apk` (old v1.0.0 file removed).

---

## Build – Android APK for sharing (08 Dec 2026)
- Logo: downloaded the website logo `uploads/dark_logo/trimmed/darklogo-…-v2.png` → `assets/images/logo.png` (in-app logo).
- Launcher icon: same logo, centred on white, in `android/app/src/main/res/mipmap-*/ic_launcher.png` (48 / 72 / 96 / 144 / 192 px). The default Flutter icon is gone.
- App name on the phone: `AndroidManifest.xml` label `lms_mobile_app` → `IT Academy LMS`.
- `flutter build apk --release` → `build/app/outputs/flutter-apk/app-release.apk` (53.7 MB), copied to the Desktop as `IT-Academy-LMS-v1.0.0.apk`.
- Still signed with the debug key (fine for sharing; a real keystore is needed for Play Store).
- Known: the 17 responsive layout issues from `test/responsive_audit_test.dart` are not fixed yet in this build.

---

## Phase 2 – Instructor panel (I02–I17) · ✅ Done – waiting for review (08 Dec 2026)

### Step 0 – Project review
- Read the whole project again: spec (59 screens), README, all 46 Dart files.
- `flutter analyze` → no issues. Phase 1 is complete and clean.
- Instructor screens I02–I17 were placeholders (`views/instructor/phase2_placeholder.dart`);
  routes, `InstructorController` and the static instructor data already existed.

### Step 1 – InstructorController (`controllers/instructor_controller.dart`)
- Courses: `saveCourse` (instructor can only save private / draft / pending – never active), counters for paid / free.
- Curriculum: `EditableSection`, add / rename / delete / sort sections (no duplicate titles), add / edit / move / delete / sort lessons.
- Video upload: `VideoUpload` simulates the chunked background upload (progress, pause / resume); `uploads` list keeps running after the lesson sheet closes.
- Quiz: settings with checks (pass mark ≤ total, duration hh:mm:ss), questions add / edit / delete / sort.
- Live classes: `saveLiveClass` (add or edit), remove.
- Earnings: `validateAddress` per wallet type (USDT TRC20/ERC20, USDC / Ethereum / BNB 0x…, Bitcoin), one pending request, amount 1 … balance, `totalPaidOut`, `money()` formatter.
- Wallets: one address per type. Resume: add / edit / remove. Blogs: `blogsAllowed` flag, new / edited posts go to "pending".
- `data/static_data.dart`: demo USDT address changed to a valid TRC20 format.

### Step 2 – Courses (`views/instructor/instructor_course_views.dart`)
- **I02 My Courses** – counters (active, pending, upcoming, paid, free), search, filter sheet (category, status, price), course cards with status badge, menu: Edit, Curriculum, Duplicate, View on site, Preview in player, Delete (confirm). "Create course" button.
- **I03 Course wizard** – 4 steps (Basic → Media → Curriculum → Publish) with step bar. Every "Save & Continue" saves a draft (draft id kept). Basic: title, subtitle, category, level, language, free/paid, price, discount (edit), expiry, drip on/off, repeatable lists. Media: thumbnail 400×267, banner, preview video, description. Edit extras: SEO (meta, OG image), drip rules, course dump file. Publish: Private / Draft / Submit for review.
- **I04 Curriculum** – `CurriculumEditor` (also embedded in wizard step 3): drag-to-sort sections and lessons, rename / delete, lesson sheet (title, section, video or document, MP4 pick, description, summary, attachments), background upload card with pause / resume.
- **I05 Quiz & Questions** – tabs Quiz (settings), Questions (drag-sort, add / edit sheet for MCQ one / many, fill in the blanks, true / false), Results (participant → attempts → answer preview).
- **I06 Assessments** – courses → sections → quizzes & results.
- Route `courseWizard` now takes the course index (`int?`) instead of a `CourseModel`, so duplicated courses are edited correctly.
- Uses `onReorderItem` (the old `onReorder` is deprecated in Flutter 3.50).

### Step 3 – Money (`views/instructor/instructor_money_views.dart`)
- New `core/utils/date_format.dart` – `DateFmt` (format / parse "08 Dec 2026", time "07:30 PM", range check, demo "today").
- **I07 Sales Report** – date range picker (default this month), counters (sales, total amount, your revenue), sale cards (invoice, course, student, amount, instructor revenue, date), totals.
- **I12 Earnings & Withdraw** – balance card (available, total paid out), pending request card with Cancel, Withdraw sheet (amount 1 … balance with "Max", saved wallet or new wallet + type + address + "save this wallet", address checked per type), history with date range, status badge, copyable tx hash, admin note. Withdraw is disabled while a request is pending.
- **I13 Payout Settings** – saved wallets (copy, change, remove), add / change sheet with address check and "one per type" warning.
- I01 Dashboard balance card now reads available balance and total paid out from the controller.

### Step 4 – Live, students, resume, blogs, More (`views/instructor/instructor_other_views.dart`)
- **I08 Live Classes** – tabs Live & Upcoming / Archive with counts, search, host cards with Edit, Delete (also deletes the Zoom meeting) and Start (Zoom as host in the app).
- **I09 Add / Edit Live Class** – category, topic, date picker, start-time picker, duration (min 10), price (0 = free), description; "creating Zoom meeting" loading state.
- **I10 Enrolled Students** – search by name / email / course, progress bar, details sheet, Message → chat.
- **I16 Resume** – education cards, add / edit sheet (degree, institute, from / to year, description), remove.
- **I17 My Blogs** – hidden when the admin turned instructor blogs off; posts with published / pending badge, edit, delete. **Blog editor** – title, category, picture, content, keywords, SEO; saving sends it for admin approval.
- **More tab** – profile card (public profile link) + groups: Teaching (Assessments, Sales Report, Curriculum), Community (Students, Messages, Notifications with unread badge, Support), Earnings (Payout Settings), Settings (Profile, Resume, My Blogs, App Settings), Website (courses, vouchers, blog, help), Log out.
- Route `blogEditor` now takes the post index (`int?`).
- Removed `views/instructor/phase2_placeholder.dart` (no placeholders left).

### Step 5 – Checks
- New `test/instructor_screens_test.dart` (24 tests with the old splash test): every I02–I17 screen renders without errors on a phone-size screen, instructor shell tabs, wizard walk-through, quiz tabs, withdraw sheet, wallet address rules, withdraw rules, duplicate section / pass-mark rules.
- Fixed an overflow found by the tests on the I02 counter boxes.
- `flutter analyze` → no issues · `flutter test` → all 24 passed.

---

## Phase 1 – Setup, Public app, Student panel · ✅ Done (08 Dec 2026)

- Flutter project `lms_mobile_app`, MVC folders (`models`, `data`, `controllers`, `views`, `core`).
- Brand from the website (`common.css`): colours, Poppins font, logo, course thumbnails.
- Named routes for every screen + login guard (`core/routes/app_routes.dart`).
- Role-based shells: Guest / Student / Instructor bottom tabs (`views/shell/main_shell.dart`).
- Public screens F01–F24, Student screens S01–S18, Instructor Dashboard I01.
- Shared widgets: cards, badges, charts (no package), logo, help FAB.
- Static demo login (Student / Instructor), coupon `ITA20`, certificate `ITA-CERT-7F21A9`.
