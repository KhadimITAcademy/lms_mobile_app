# iPhone / iPad (.ipa) and Mac (.dmg) build – on a Mac

iOS and macOS apps can only be built on a Mac with Xcode. This folder is ready for it.

## 1. One-time setup on the Mac
1. Install **Xcode** (App Store), open it once and accept the licence.
2. Install **Flutter** (stable, 3.50 or newer): https://docs.flutter.dev/get-started/install/macos
3. Install **CocoaPods**: `sudo gem install cocoapods` (or `brew install cocoapods`).
4. Check: `flutter doctor` – the Xcode and CocoaPods lines must be green.
5. Unzip this folder, open Terminal in it and run `chmod +x tool/*.sh`.

## 2. Try it on an iPhone connected by cable (no App Store needed)
1. `flutter pub get && cd ios && pod install && cd ..`
2. `open ios/Runner.xcworkspace` → Runner → **Signing & Capabilities**:
   - Team: your Apple ID (a free Apple ID works for your own phone, 7 days) or the company Apple Developer team.
   - Bundle Identifier: `lms.itacademypro.com` (with a free Apple ID you may have to add something, e.g. `lms.itacademypro.com.test`).
   - **+ Capability → In-App Purchase** (needs the paid Apple Developer team).
3. iPhone: Settings → Privacy & Security → **Developer Mode** on.
4. `flutter run --release --dart-define=API_BASE_URL=https://lms.itacademypro.com`
5. First start: iPhone → Settings → General → VPN & Device Management → trust your Apple ID.

## 3. Build the .ipa (TestFlight / App Store, other people's iPhones)
Needs the paid Apple Developer account (99 USD / year) and the app created in App Store Connect
(bundle id `lms.itacademypro.com`).
```
./tool/build_ios_ipa.sh
```
→ `build/ios/ipa/*.ipa`. Upload it with the **Transporter** app (Mac App Store). After a few minutes it
appears in App Store Connect → TestFlight; add testers by email, they install it with the TestFlight app.
An .ipa cannot be installed on another iPhone just by copying it (Apple allows only TestFlight, the App
Store, or phones registered in the developer account).

## 4. Build the Mac app (.dmg)
```
./tool/build_macos_dmg.sh
```
→ `dist/LMS-ITACADEMY-PRO-<version>.dmg` (Apple silicon + Intel, macOS 12+). Open the DMG and drag the
app to Applications. Unsigned: the first time right-click the app → Open. For other people's Macs
sign + notarize it (see the top of the script).

## 5. Payments
- iPhone / iPad: admin > Settings > Payment > **Apple In-App Purchase** on (Issuer ID, Key ID, .p8 key,
  one Consumable product per price `lms_<cents>` in App Store Connect) → the app shows only Apple.
  Off → the website gateways the admin turned on (Apple Pay included).
- Test purchases: App Store Connect → Users and Access → **Sandbox** testers; admin test mode = Yes.
- Mac app: the website gateways (opened in the browser).
- Every payment: admin > Payment Report > **Payment History** ("Paid from" column) and
  **App Store purchases** (Google Play + Apple, also failed ones).
