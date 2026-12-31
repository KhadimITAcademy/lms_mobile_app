# ITACADEMYLMS – Flutter mobile app

The mobile app of IT Academy Pro LMS (public site, student panel, instructor panel).
Spec: `../ITACADEMYLMS_Mobile_App_Documentation.pdf` (screens F01–F24, S01–S18, I01–I17).

The app is being connected to the new Laravel API `/api/v1` phase by phase (no database changes on the server). Screens not connected yet still show static data from `lib/data/static_data.dart`. Laravel side record: `lms/completed/work-done-mobile-api.md`.

## Brand
Taken from the website (`public/assets/frontend/lms/common/common.css`):
primary `#076FE6`, primary-dark `#0562CE`, navy `#1B4597`, dark `#04152C`,
font **Poppins**, logo from `uploads/dark_logo`, course thumbnails from `uploads/course-thumbnail`.

## Folder structure (MVC)
```
lib/
  main.dart                 app entry
  core/theme/               colours + ThemeData        (app_colors, app_theme)
  core/routes/              all named routes + login guard
  core/utils/               small helpers (date format)
  models/                   Model  – plain data classes
  data/static_data.dart     dummy data (later: API repositories)
  controllers/              Controller – ChangeNotifier classes (auth, catalog, cart,
                            learning, exam booking, notifications, instructor)
  views/                    View
    shell/                  role-based bottom tabs (Guest / Student / Instructor)
    public/                 F01–F24
    student/                S01–S18
    instructor/             I01–I17
    widgets/                shared widgets (cards, badges, charts, logo…)
```
No state-management package: views listen to controllers with `ListenableBuilder`.

## Login
Log In / Sign Up use the server (`/api/v1/auth`). Student and instructor accounts open their own panel; admin accounts are sent to the website. For local testing see `lms/completed/work-done-mobile-api.md` (test server whose emails go to the log). Public pages (home, courses, instructors, blog, vouchers, exam booking choices, info pages, certificate check) read the server since API Phase 3. Since API Phase 4 the cart, coupons, checkout (incl. guest checkout and gifts), training / voucher purchase, exam booking and NCTA booking use the server, and payment opens the website's own payment page (same gateways as the website). Since API Phase 5.1 the student dashboard, My Courses, the course player (video stream, progress, mark as complete, drip lock, resources), quizzes and certificates use the server. Since API Phase 5.2 purchase history, invoices (PDF download / share / print), My Vouchers + voucher offers (request, pay), exam + NCTA bookings (details, pay) and My Trainings use the server. Since API Phase 5.3 the account pages (profile, photo, password, wishlist, reviews, live classes, teachers, messages, support tickets, become instructor) and blog like / comment use the server. Since API Phase 7 in-app notifications (student + instructor) come from the server. Since API Phase 6 the whole instructor panel (dashboard, courses, wizard, curriculum + video upload, quiz, assessments, sales, earnings + withdraw, wallets, students, live classes, resume, blogs) uses the server.

## Phases

| Phase | Scope | Status |
|---|---|---|
| 1 | Setup, MVC structure, theme/logo, routes, shells, **Public F01–F24**, **Student S01–S18**, Instructor Dashboard I01 | ✅ Done |
| 2 | **Instructor I02–I17** (courses, curriculum wizard, quiz, live classes, earnings/withdraw, wallets, students, resume, blogs, More menu) | ✅ Done – waiting for your review |
| 2.1 | **Mobile responsive fixes + Android build** (all screens on small phones, large font, landscape; Home page carousel; shareable APK) | ✅ Done (v1.0.5) |
| 3 | Polish: dark mode, Urdu, animations, empty/loading states, real images | ⏳ Later |
| 4 | API integration – new Laravel `/api/v1` (Sanctum token, payments, Zoom SDK, video stream) | 🔄 API Phase 1 (foundation, settings) + Phase 2 (auth) + **Phase 3 (public data: home, categories, courses, course details, training formats, instructors, blog, exam vouchers, exam booking choices + slots, about, contact form, careers, FAQ, help center, NCTA, policies, certificate check, newsletter)** done (v1.0.8). **Phase 4 (cart, coupon, checkout, guest checkout, gift, payment via the website gateways in a WebView, offline receipt, training + voucher purchase, exam booking + NCTA submit)** done (v1.0.9). **Phase 5.1 (student dashboard, my courses, course player + video stream, progress, quiz, certificates)** done. **Phase 5.2 (purchase history, invoice PDF, vouchers + offers, exam / NCTA bookings, trainings)** done (v1.0.10). **Phase 5.3 (profile, photo, password, wishlist, reviews, become instructor, teachers, live classes, messages, support tickets, blog like / comment, career apply)** done (v1.0.11). **Phase 6 (instructor panel)** done (v1.0.12). **Phase 7 (notifications, full flow test, live build)** done (v1.0.13). |

## API connection (Phase 4)
**The server address is set in ONE place:** `lib/core/config/app_config.dart` → `baseUrl`
(the Laravel site address, without `/api` and without a `/` at the end).

| Where the backend runs | `baseUrl` |
|---|---|
| Live website | `https://lms.itacademypro.com` (default) |
| `php artisan serve` + Android emulator | `http://10.0.2.2:8000` |
| `php artisan serve --host=0.0.0.0` + real phone on same Wi-Fi | `http://<PC IP>:8000` |
| `php artisan serve` + Chrome / Windows app | `http://127.0.0.1:8000` |

Without editing the file: `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000`
(same flag works for `flutter build apk`).

- Endpoints: `lib/core/network/api_endpoints.dart` (copied from `itacademylms/routes/api.php`).
- Calls: `ApiClient.instance.get(...)` / `.post(...)` in `lib/core/network/api_client.dart`
  – adds `Accept: application/json` and the Sanctum `Bearer` token, turns Laravel errors
  (`message`, 422 `errors`) into a readable `ApiException`.
- Plain `http://` (local artisan) works only in **debug** builds; release APKs need `https://`.

### Phase 1 – screen checklist
**Public:** F01 Splash · F02 Onboarding · F03 Home · F04 Search · F05 Categories ·
F06 Course List + filters · F07 Course Details · F08 Training Formats · F09 Become Instructor ·
F10 Instructors + Profile · F11 Voucher Vendors · F12 Vendor Vouchers + details ·
F13 Blog list + details · F14 Exam Booking (6 steps) · F15 Certificate Verification ·
F16 About / Contact / Careers / FAQ / Help Center / NCTA / Legal / Newsletter · F17 Cart ·
F18 Checkout (online + offline receipt + gift) · F19 Payment Result · F20 Log In ·
F21 Sign Up + OTP + Forgot / Reset · F22 Notifications · F23 Settings · F24 Help button + AI chatbot

**Student:** S01 Dashboard · S02 My Courses · S03 Course Player · S04 Quiz + result ·
S05 Certificates · S06 Trainings · S07 Live Classes · S08 Teachers · S09 Messages + chat ·
S10 Wishlist · S11 Purchase History + Invoice · S12 My Vouchers · S13 Exam Bookings + details ·
S14 Support tickets · S15 Profile Settings · S16 Become Instructor · S17 Gift · S18 Reviews

**Instructor (early):** I01 Dashboard (revenue chart, profile views, rating trend).
I11, I14, I15 reuse the shared Notifications, Support and Profile Settings screens.

### Phase 2 – screen checklist
**Instructor:** I02 My Courses (counters, search, filters, actions) · I03 Create / Edit Course wizard
(Basic → Media → Curriculum → Publish; SEO, drip rules, dump file on edit) · I04 Curriculum
(drag-sort sections & lessons, lesson sheet, background video upload with pause / resume) ·
I05 Quiz & Questions (settings, MCQ / many / fill-blank / true-false, results) · I06 Assessments ·
I07 Sales Report · I08 Live Classes (host) · I09 Add / Edit Live Class · I10 Enrolled Students ·
I11 Notifications (shared) · I12 Earnings & Withdraw · I13 Payout Settings (wallets) ·
I14 Support (shared) · I15 Profile Settings (shared) · I16 Resume · I17 My Blogs + editor · More menu

### Phase 2.1 – responsive + build (08 Dec 2026)
**Responsive check** – every screen opened on 7 sizes (small phone 320 wide, 360, 393,
large system font 1.3×, landscape, tablet). 17 overflow spots found and fixed → 0:
Course Details (training formats), My Learning (buttons, lessons line), Student Dashboard /
Help Center / Vouchers / Become Instructor grids (new `AutoGrid`), Onboarding and Payment
Result (scroll on short screens), Course Player (landscape: video left, lesson right),
Login / Signup rows, Blogs, Training, Support tickets, instructor counters, price text.

**Home page** (from screenshots):
- Hero: **Explore · Book Exam · NCTA** – three buttons on one line.
- Featured Courses: **carousel** – 2 full cards per screen (3 on tablet), ‹ › arrows,
  snaps to a card after a swipe (`CourseCarousel`).
- What Our Students Say: always-visible **scroll bar** under the reviews.
- Counter cards same height; hero text follows the phone's font size.
- Guest bottom tab "Exam Booking" → **"Exams"** (fits one line).
- Lists can be dragged with a mouse / trackpad too (desktop, web, emulator).

**Shared widgets added:** `AutoGrid`, `HorizontalCards` (common_widgets.dart),
`CourseCarousel` (course_card.dart).

**Android build:** app name **IT Academy LMS**, launcher icon = website logo, shareable
APK ~32 MB for 32-bit + 64-bit phones (see *Build* below). Latest file on the Desktop:
`IT-Academy-LMS-latest.apk`.

All changes, step by step: see **CHANGELOG.md**.

## Tests
```
flutter analyze
flutter test        # test/instructor_screens_test.dart opens every I02–I17 screen
                    # test/responsive_audit_test.dart opens every screen on 7 sizes
                    #   (320×568, 360×640, 393×851, 360×740 + font 1.3×, 320 wide full
                    #   length, landscape 740×360, tablet 800×1280) and fails on any
                    #   overflow; details in build/responsive_report.txt
                    # test/home_social_footer_test.dart – home footer social icons
                    # test/home_carousel_test.dart – Featured carousel: 2 cards per
                    #   screen, Next moves one card, arrows hide at the ends
```
844 tests, all passing (15 Dec 2026, Apple In-App Purchase). `test/app_store_billing_test.dart` – App Store payment.

## Run
```
flutter pub get
flutter run
```

## Build (iPhone / iPad and Mac) – on a Mac only
iOS and macOS cannot be built on Windows (Xcode is needed). On a Mac with Xcode + CocoaPods:
```
./tool/build_ios_ipa.sh      # → build/ios/ipa/*.ipa  (upload with Transporter → TestFlight / App Store)
./tool/build_macos_dmg.sh    # → dist/LMS-ITACADEMY-PRO-<version>.dmg  (Apple silicon + Intel Macs)
```
- Bundle id (both): **`lms.itacademypro.com`**, name "LMS ITACADEMY PRO", iOS 15+ / macOS 12+.
- First time in Xcode (`ios/Runner.xcworkspace`): Signing & Capabilities → your Team + capability
  **In-App Purchase**.
- Payments: iPhone / iPad = Apple In-App Purchase when the admin turned it on (admin > Settings >
  Payment > Apple In-App Purchase: bundle id, product prefix, Issuer ID, Key ID, .p8 key; one Consumable
  per price `lms_<cents>` in App Store Connect), otherwise the website gateways (Apple Pay included).
  Mac = the website gateways.
- DMG for other people's Macs: sign with a Developer ID certificate + notarize (see the script header).

## Build (Android APK)
**For sharing (use this)** – one APK for every real phone (32-bit + 64-bit), without the
emulator part, code obfuscated, ~32 MB:
```
flutter build apk --release --target-platform android-arm,android-arm64 --obfuscate --split-debug-info=build/symbols/v1.0.5
# → build/app/outputs/flutter-apk/app-release.apk
```
Do **not** share only the arm64 APK: many phones have a 64-bit chip but run 32-bit
Android, and say "App not compatible" (seen on a test phone, 08 Dec 2026).

Other options:
- One APK per processor (smallest, but you must pick the right one per phone):
  `flutter build apk --release --split-per-abi ...` → arm64-v8a ~18 MB, armeabi-v7a ~16 MB, x86_64 ~19 MB (emulator).
- Universal incl. emulator (~54 MB): `flutter build apk --release`.
- Play Store: see "Google Play release" below.
- App name on the phone: **IT Academy Pro LMS**; launcher icon = website logo (`uploads/dark_logo`).
- Release builds use the upload key of `android/key.properties`; without it they stay unsigned.
- `build/symbols/<version>` is needed to read crash stack traces of an obfuscated build
  (`flutter symbolize`). `flutter clean` deletes it – copy it somewhere safe before cleaning.

## Google Play release (Android App Bundle)
Package **`com.itacademypro.lms`** (must equal Play Console; never change it after the first upload), targetSdk / compileSdk 36.
```
flutter build appbundle --release   # → build/app/outputs/bundle/release/app-release.aab
```
- **Signing:** the upload key lives outside the project. `android/key.properties` (never in git) holds
  `storeFile`, `storePassword`, `keyAlias`, `keyPassword`. Keep a backup of the key file and passwords.
- **Version:** raise the number after `+` in `pubspec.yaml` for every upload.
- **Off in this release**, one switch each in `lib/core/config/feature_flags.dart`: `chat` (messages, AI chatbot,
  WhatsApp, support ticket conversations), `examSales` (vouchers, exam and NCTA booking), `reviews` (reviews, ratings,
  blog comments).
- **Payments on Android:** only Google Play Billing (`lib/core/payments/payment_rules.dart`). While it is off on
  the server, checkout says purchases are not available. The server verifies every purchase before a course opens.
