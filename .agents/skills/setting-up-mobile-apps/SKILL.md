---
name: setting-up-mobile-apps
description: Set up a MobAI App Builder app for building, signing, TestFlight, Google Play and CI through MobAI's mobai-apps tools, one part at a time, never handling a key or password, and keep the build commands in mobai.json right. Covers what is not set up yet, the build commands every build runs, the GitHub repository, GitHub Actions iOS builds, local build tools, iOS signing (development and store), the Android upload keystore, the App Store Connect and Google Play keys, the CI workflow, MobAI's skills, the Macs builds and CI simulators run on, and steps only the user can take. Use when asked to set up or prepare an app for builds, signing, TestFlight, App Store Connect, Google Play, CI or GitHub Actions, "set up everything", "why can't I build for iOS", "make TestFlight work", "add my iPhone to the profile", "run the simulator on my Mac mini", when creating the app's project or changing how it builds (scheme, target, flavor, folder, pods), or when a step fails because something is not set up.
---

# Setting up an App Builder app

App Builder, inside the MobAI desktop app, sets every part of an app up
itself: it writes workflows, saves repository secrets, makes keystores and
signing sets, creates the Testing project. It never commits or pushes for
you. When a call needs a file on GitHub (a workflow), MobAI writes it into
the folder and the call fails with an error naming it: commit it, push it to the
default branch, then call again. A change the call made in the folder and
went on without (mobai.json) is listed in its answer's `uncommitted` (after
the error sentence when it failed): commit and push it too. A file MobAI
wrote that someone changed since (a workflow, a skill) is never replaced:
when MobAI has a newer version, the answer's `updates` says where it is
saved. Merge it into the changed copy, keeping those changes (the version
MobAI wrote before is in the file's git history), and commit it once the
user agrees. A build that copy cannot do fails with what it lacks. Ask the user in
the chat first when you want their yes.

You call one setup per part with MobAI's mobai-apps tools and read what it
did. In a chat MobAI started, the tools already point at the chat's App and
folder, so leave `app` out. Otherwise pass `app`: the App's id, or your
folder.

Without the mobai-apps server, the same calls are HTTP routes under
`$MOBAI_API_URL/api/v1/apps/$MOBAI_APP_ID`. For example `get_setup` with
`{"area": "release", "target": "testflight"}` is `GET .../release/testflight`,
and `run_setup` is a `POST` to `.../release/testflight/setup` with `options`
as its JSON body. An error is then a 422 `{"error": "..."}`.

## Rules

1. **Never ask for a key, token or password, and never handle one.** When a
   part needs the App Store Connect key, the Google Play key, a GitHub
   sign-in, a MobAI token or a new repository's name, its setup opens
   MobAI's own form in the user's window. You never see what they enter.
2. **Never write secrets to disk.** No keys, keystores or passwords in the
   repo, `.env` files, `gradle.properties`, `build.gradle` or Xcode
   settings. Signing reaches builds through MobAI and repository secrets.
3. **Read the `note`.** Every setup says what MobAI set up and what you may
   change. Keep what it says to keep: workflow file names, inputs, secret
   names, profile names.
4. **A call that opens a form answers at once** with
   `{"waiting": "..."}`. When the user answers the form, a message says how
   they answered.
5. **Keep the build commands in mobai.json right. This is not optional.**
   Every build of the app runs them: App Builder's simulator, emulator,
   iPhone, TestFlight and Google Play builds, the user's other Macs, CI and
   GitHub iOS builds. Whenever you create the app's project, or change
   anything a build depends on (scheme, target, product name, flavor,
   folder layout, pods, a build step), set or update every entry for each
   platform (debug, device, release, simulatorRelease, releaseApk), run the
   debug one yourself and check the app
   it names exists. A wrong or missing entry breaks builds everywhere. See
   "Build commands" below.

## Build commands (mobai.json)

`mobai.json` sits at the app's folder (or a folder above it in the same
repository, for monorepos) and is committed. Its `build` says how the app
builds, per platform: `debug` for an iOS simulator and an Android emulator
or phone, `device` for a Debug build for iPhones (what Run on device installs
and hot reloads; a `.app` is packed into the IPA), `release` for the stores
(an IPA, also used for Release iPhone builds; an Android App Bundle),
`simulatorRelease` for a Release `.app` the iOS simulator runs and
`releaseApk` for a Release APK phones and emulators install. The last two
are what the CI tests and Run's Release mode run. Flutter has no
`simulatorRelease`: it builds only Debug for the simulator, so CI tests a
Flutter app's Debug build there.

```json
{
  "project": "<Testing project id>",
  "build": {
    "ios": {
      "debug": {"command": "xcodebuild -project Shelf.xcodeproj -scheme Shelf -configuration Debug -sdk iphonesimulator -derivedDataPath build build", "app": "build/Build/Products/Debug-iphonesimulator/*.app"},
      "device": {"command": "xcodebuild -project Shelf.xcodeproj -scheme Shelf -configuration Debug -destination generic/platform=iOS -derivedDataPath build -allowProvisioningUpdates build", "app": "build/Build/Products/Debug-iphoneos/*.app"},
      "release": {"command": "xcodebuild -project Shelf.xcodeproj -scheme Shelf -configuration Release -destination generic/platform=iOS -archivePath build/App.xcarchive -allowProvisioningUpdates archive && xcodebuild -exportArchive -archivePath build/App.xcarchive -exportOptionsPlist \"$MOBAI_EXPORT_OPTIONS\" -exportPath build/ipa -allowProvisioningUpdates", "app": "build/ipa/*.ipa"},
      "simulatorRelease": {"command": "xcodebuild -project Shelf.xcodeproj -scheme Shelf -configuration Release -sdk iphonesimulator -derivedDataPath build build", "app": "build/Build/Products/Release-iphonesimulator/*.app"}
    },
    "android": {
      "debug": {"command": "./gradlew assembleDebug", "app": "app/build/outputs/apk/debug/*.apk"},
      "release": {"command": "./gradlew bundleRelease", "app": "app/build/outputs/bundle/release/*.aab"},
      "releaseApk": {"command": "./gradlew assembleRelease", "app": "app/build/outputs/apk/release/*.apk"}
    }
  }
}
```

- `command` runs with bash in the folder holding mobai.json. Keep it one
  short line (`cd apps/mobile && ...` for a project below that folder).
- `app` is the built `.app`, `.apk`, `.ipa` or `.aab`, relative to the same
  folder; `*` matches any name and the newest match wins.
- **Signing never goes in the file or the project.** MobAI passes it in: an
  iOS release command exports with `-exportOptionsPlist "$MOBAI_EXPORT_OPTIONS"`
  (Flutter: `flutter build ipa --export-options-plist "$MOBAI_EXPORT_OPTIONS"`),
  which MobAI writes for the build (development or App Store); on GitHub
  the signing also arrives through `XCODE_XCCONFIG_FILE`. An Android
  release command is any Gradle release task: MobAI hands Gradle the upload
  keystore through its injected signing properties (the CI workflow, a
  throwaway key it makes on each run).
- **Do NOT add build-speed settings** (`ARCHS`, Xcode's compile cache,
  `XCODE_XCCONFIG_FILE`) to an iOS command. On a Mac with Xcode, MobAI's
  simulator builds and iPhone Debug builds already get them through
  `XCODE_XCCONFIG_FILE`, and a command that sets its own replaces MobAI's.
  When a build fails with them, MobAI builds again without them; the log
  then says `Building again with the project's own settings`.
- React Native and Expo debug builds use the Debug configuration, so
  MobAI's hot reload works. The app loads its JavaScript from Metro, which
  MobAI runs for hot reload sessions. Release builds carry their
  JavaScript, so the CI tests run without Metro.
- Keep every other field (`project`, `name`, anything unknown) as it is.

Check the debug entry before you commit it, on a computer with Xcode for
iOS (elsewhere, and for a release build, which needs MobAI's signing, build
it with `start_build`):

```sh
cd "<folder holding mobai.json>"
bash -c "$(jq -r .build.ios.debug.command mobai.json)" && ls -d $(jq -r .build.ios.debug.app mobai.json)
```

Commit mobai.json with your change. The user can also edit the commands in
MobAI (App menu, Build commands).

## Step 1: what is not set up

Call `get_app`. Its `setup` field lists every part that applies to the app:

```json
[
  {"area": "repo", "ready": true, "message": "On GitHub as acme/shelf."},
  {"area": "release", "target": "testflight", "ready": false, "message": "Add an App Store Connect API key to upload."},
  {"area": "ci", "ready": false, "message": "MobAI will create a Testing project for Shelf. ..."}
]
```

Set up the parts that are not `ready` and that the user asked for. "Set up
everything" means every part in the list.

## Step 2: set up a part

Each part has a state and a setup, both named by `area` and `target`:

- state: `get_setup` with `{"area": "release", "target": "testflight"}`
- setup: `run_setup` with `{"area": "release", "target": "testflight"}`

| Part | `area`, `target` | Setup does | May ask the user for |
|---|---|---|---|
| Repository | `repo` | makes a GitHub repository and pushes the folder | GitHub sign-in, the repository's owner, name and visibility |
| GitHub iOS builds | `build`, `github` | adds or updates the iOS build workflow on the default branch | GitHub sign-in, a repository |
| Local builds | `build`, `local` | checks this machine's build tools | nothing: missing tools come back as a `userAction` |
| iOS signing | `signing`, `ios` (`get_setup` takes `"options": {"type": "development"}`) | `"options": {"type": "development"}` (the user's connected iPhones) or `{"type": "store"}`, with `"method"`: `"key"` (the ASC Key: certificate, profile, repository secrets, mobai.json), `"files"` (the user's own files saved in App Builder) or `"appleid"` (development only, signed on this computer at install); without `method`, the one the user picked (`details.method`) | App Store Connect key |
| Android signing | `signing`, `android` | makes the upload keystore | nothing |
| TestFlight | `release`, `testflight` | checks the key with Apple, sets up store signing and the workflow (GitHub builds), checks the app record | App Store Connect key |
| Google Play | `release`, `play` | makes the keystore if missing, checks with Google that the key may release the app | Google Play key |
| CI | `ci` | Testing project, `MOBAI_API_KEY` secret, `.github/workflows/mobai-tests.yml` | GitHub sign-in, a repository |
| Skills | `skills` | adds MobAI's skills to the app's folder | nothing |

Only iOS signing takes `options` (`type`, `method`). Every
setup is safe to call again: what is already there is kept, an expired
certificate or profile is replaced, and a newly connected iPhone is added to
the development profile.

## Step 3: read the answer

```json
{
  "area": "build", "target": "github", "ready": true,
  "message": ".github/workflows/ios-build.yml is on main in acme/shelf.",
  "details": {"workflow": ".github/workflows/ios-build.yml", "branch": "main"},
  "note": "MobAI added .github/workflows/ios-build.yml on main in acme/shelf. ... keep its file name, its inputs and the secret names."
}
```

| Field | What to do |
|---|---|
| `ready: true` + `note` | done; tell the user the note in a sentence, follow its "keep" list if you edit files |
| `userAction` | a step only the user can take (create the app in App Store Connect, invite the service account in Play Console, merge a pull request, install a tool). Give them `userAction.text` and `userAction.link`, then call the setup again when they say it is done |
| `cancelled: true` | the user closed MobAI's form; stop and ask them whether to go on |
| the tool's error | App Builder's own sentence; act on it or tell the user |

## Order

Parts depend on each other; each setup takes the steps before it on its own
(a CI setup on a folder without a repository asks for one first), so this
order only avoids surprises:

1. `skills`
2. `repo`, when the user wants GitHub builds, CI or iOS builds without Xcode
3. `build` `local`, or `build` `github` for iOS on a machine without Xcode
   (`get_app` shows `ios.buildsOn`)
4. `signing` `ios` with type `development` to run builds on the user's
   iPhones (GitHub builds), `signing` `android`
5. `release` `testflight`, `release` `play`
6. `ci`

On a Mac with Xcode, local iOS builds sign with Xcode's own account: skip
`build` `github` and `signing` `ios` unless the user wants GitHub builds or
CI to sign.

## Macs for iPhone builds and CI simulators

iPhone builds and CI simulators run on the App's runners: this Mac, the
user's own Macs over SSH, sandbox Macs a provider makes when needed (billed
to the user's account with that provider), and GitHub Macs (on the user's
Actions minutes).

- Adding a Mac is the user's step, in MobAI's Runners tab (Add a Mac).
- `set_runner_setup` changes a runner's Xcode and simulators, which changes
  what the user's Run list offers: ask first.
- Using them (which runner, which simulator, what each costs): the
  building-ios-apps skill.

## Do NOT

- Do NOT leave mobai.json's build commands out of date after changing how
  the app builds, and do NOT replace one the user set with your own guess
  without checking it builds.

- Do NOT ask the user to paste a key, a token, a password or a keystore
  into chat, a file or a terminal.
- Do NOT create workflows, secrets, keystores or profiles by hand while a
  setup exists for them; call the setup and edit what it made if needed.
- Do NOT rename what a note says to keep.
- Do NOT upload or release from this skill. Uploading to TestFlight or
  Google Play is the releasing-mobile-apps skill's job, with the user's yes.
