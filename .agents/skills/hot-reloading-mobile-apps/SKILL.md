---
name: hot-reloading-mobile-apps
description: Run a Flutter, React Native or native iOS (SwiftUI or UIKit) app with hot reload on a device through MobAI's MCP tools (start_hot_reload, hot_reload, get_hot_reload, stop_hot_reload), including an iPhone from Windows or Linux with no Mac and a CI simulator on a runner, and reload it after each change without a rebuild. MobAI runs flutter attach, flutter run, Metro or SwiftUI hot reload itself, because an agent cannot press r in them; the agent starts the session, edits code, reads the reload result and stops it with the tools. On a CI simulator saving reloads nothing: the agent calls hot_reload after its edits. Use when iterating on a Flutter, React Native or native iOS (SwiftUI or UIKit) app's UI or logic, when asked to "hot reload", "hot restart", "fast refresh", "run it with live reload", "see changes without rebuilding", "run flutter on my iPhone from Windows", or when a build, install and launch cycle is slowing work down.
---

# Hot reloading mobile apps

MobAI runs the hot reload tool and keeps it running; you drive it with
MobAI's four MCP tools: `start_hot_reload`, `hot_reload`, `get_hot_reload`
and `stop_hot_reload`. On a device of this computer, saving a file reloads the app on its
own (Flutter's file watcher, React Native's Fast Refresh, MobAI's SwiftUI
watcher), so most of the loop is: edit, save, read the result, check the
screen.

On a CI simulator the session runs on the simulator's runner, which never
sees your saves: saving reloads nothing there, whatever the framework. After
your edits, call `hot_reload` (step 4). It sends the folder as it is to
the runner and reloads, in a few seconds.

Never run `flutter run`, `flutter attach` or Metro yourself to get hot
reload: they wait for a key press you cannot send.

Builds, runners and runs go through MobAI's `mobai-apps` tools
(`start_build`, `list_runners` and the rest below). In a chat MobAI started
they work on this App, so leave `app` out. Without the mobai-apps server,
the same calls are HTTP routes under `$MOBAI_API_URL/api/v1/apps/$MOBAI_APP_ID`,
for example `curl -s -X POST "$MOBAI_API_URL/api/v1/apps/$MOBAI_APP_ID/builds" -d '{"platform":"ios","kind":"device"}'`.
Without MobAI's MCP server, the hot reload tools are the routes
`POST|GET|DELETE $MOBAI_API_URL/api/v1/devices/<device id>/dev`,
`POST .../dev/reload` and `POST .../rebuild`, with the same fields.

## Step 1: claim the device

Use a device on this computer when there is one that runs the app: a
simulator here, an emulator or a connected phone. Start a CI simulator only
when the user asked for one, or when this computer has none, such as a
machine without Xcode for iOS. It runs on one of the App's runners, and some
cost the user: the building-ios-apps skill says which, and how to start one.

Claim it with `claim_device`; the tools then carry the claim on every call.

## Step 2: a debug build on the device, when the session needs one

| Framework and device | What the session runs | Needs an installed debug build |
|---|---|---|
| Flutter, iPhone, machine without Xcode | `flutter attach` through MobAI's iOS device | yes, plus its bundle id |
| Flutter, Android, or iOS on a Mac with Xcode | `flutter run`, which builds and installs | no |
| React Native or Expo, iPhone or simulator | Metro, then the app launched pointed at it | yes, plus its bundle id |
| React Native or Expo, Android | Metro, `adb reverse` of its port, then the app launched | yes, plus its package name |
| Native iOS (SwiftUI or UIKit), simulator here | MobAI's SwiftUI hot reload, on the simulator build MobAI made of the folder | yes: a `simulator` Debug build MobAI made of that folder |
| Flutter, React Native or native iOS, CI simulator | the session on the simulator's runner, attached to the build installed there; reloads only when you ask, each first sending the folder as it is | no |

A session belongs to its device: one may already run on a device you hold
(the user's Run on device starts one, and a CI simulator's starts when it
joins). `get_hot_reload` shows it; reload it rather than starting another.

Hot reload needs a Debug build: iOS `device` for an iPhone or `simulator`
for a simulator here, Android `debug`. SwiftUI hot reload runs on simulators
only, never on an iPhone. `development`, `store` and the
release kinds have no hot reload. How to build and install one, sign it for
an iPhone, or start a CI simulator: the building-ios-apps and
building-android-apps skills. The bundle id is the target's `bundleId` in
`get_app`.

`run_build` installs a build and starts the session in one call, as Run in
MobAI does, from the App's own folder. `run_on_device` with
`{"device_id": "<device id>", "configuration": "debug"}` builds as well.
Pass `"debug"`: without it MobAI builds what the user picked in Run's
Debug / Release switch, and a Release build has no hot reload. Working in a
git worktree, install the build and start the session yourself (step 3)
with your worktree as `dir`. A CI simulator follows that switch too, except
for Flutter, which always runs Debug on a simulator.

## Step 3: start the session

`start_hot_reload` with:

- `framework`: `flutter`, `react-native` (Expo too) or `swiftui`. Left out,
  MobAI reads it from `dir`.
- `dir`: the project's folder, the one with `pubspec.yaml`, `package.json` or
  the Xcode project, or the same folder in your worktree. For SwiftUI, MobAI
  must have built that folder for the simulator first (`start_build` with
  `dir`), or the session says there is no build to hot reload.
- `bundle_id`: when step 2 says the session needs it.
- `attach`: `true` when you just installed a debug build of this code. Flutter
  then attaches to it on every device instead of `flutter run` building again.
- `metro_port`: React Native only, 8081 when left out. A Metro already
  listening there is used as it is.

The call answers when the app runs with hot reload on, which takes seconds
for `flutter attach` and React Native, and as long as a build for
`flutter run`. It answers the running session, or an error holding the
failed session with `error` and the `log` that says why. `flutter attach` hot restarts the app once as it
starts, so it runs the code in the folder: that is the first `Restarted
application` in the log. A project that pins Flutter with fvm runs on its
pinned version, whatever `flutter` on PATH is.

```json
{"deviceId": "...", "framework": "flutter", "state": "running",
 "vmServiceUrl": "http://127.0.0.1:50123/kKx2tUbXYuM=/", "log": ["..."]}
```

## Step 4: change code and check

1. Edit and save. Flutter reloads on saves of `.dart` files under `lib/`;
   React Native's Fast Refresh reloads on save; a native iOS app (SwiftUI or
   UIKit) reloads on saves of the app's Swift files. **On a CI simulator saving reloads nothing**: when
   your edits are ready, call `hot_reload`. It sends the folder as it is
   to the runner and reloads, in a few seconds. Call it again after each
   later change.
2. Read what happened: `get_hot_reload` with `lines: 40`.

   Flutter prints `Reloaded N of M libraries`; a compile error prints the
   error and `Try again after fixing the above error(s)`. App output is
   prefixed `[app]`, Metro's `[metro]`.
3. Check the screen with MobAI (the `controlling-mobile-devices` skill).

`hot_reload` reloads (on a CI simulator, after every change); with
`restart: true` it hot restarts, for what a hot reload cannot show
(Flutter: `main()`, `initState`, globals and static fields, enum or class
shape changes). It answers the session with `result`, what the tool
printed, or an error with the compile error when the code does not compile.

For React Native a reload asks Metro to reload the app.

## When hot reload is not enough

In a native iOS app, a Swift change hot reload cannot apply to the running app
(a stored property, initializer or signature added to a type the app was
built with, a new or renamed file, or a UIKit method UIKit already ran for
what is on screen: `viewDidLoad`, `loadView`, `awakeFromNib`, app or scene
launch) is built by `hot_reload` itself: it
builds the app again with the change, installs it, starts hot reload on it
and answers when done (a minute or more; do not call it again while it
runs), its `result` saying so.
The app restarts, so its state is reset. There is nothing else to do.

Native code in a Flutter or React Native app (Swift, Kotlin, Objective-C,
Java), native dependencies, `Info.plist`, entitlements, app icons and
`pubspec.yaml` plugins need a new build: stop the session, rebuild and
install (step 2), start again. In a native iOS app the same goes for
`Info.plist`, entitlements, assets and package dependencies.

On a CI simulator, call `hot_reload` with `rebuild: true` instead. It
builds your folder as it is on the runner with its mobai.json build,
installs and launches it, starts hot reload on it again, and answers when
done (minutes; an error with the end of the build's log when it fails). Changed dependencies still need a new
CI simulator. Never start another CI simulator to see a change: it is a new
simulator, not a rebuild of this one.
A CI simulator closes 5 minutes after its last use, and a GitHub-hosted
runner 2 minutes after its last simulator. Stopping its bridge
(`stop_bridge`) ends the simulator.

## Step 5: stop

`stop_hot_reload`. Stopping ends the tool MobAI started and the app. A Metro that was already
running stays. Starting a new session on the device stops the old one.

## Problems

| What the session says | What to do |
|---|---|
| `the developer is not trusted` | Ask the user to open Settings > General > VPN & Device Management on the iPhone and trust the developer, then start again. |
| no Dart VM service URL | The installed build is a release build: make a debug one. |
| React Native app shows a red screen about the bundle | The iPhone and this computer must be on the same Wi-Fi. The first launch asks for Local Network access: ask the user to allow it, then start again. |
| `the app started but did not connect to Metro` | The installed build is a Release build (make a debug one), or the iPhone cannot reach Metro: same Wi-Fi as this computer, and Local Network access for the app. Ask the user to check both, then start again. |
| `flutter` or `npx` not found | Flutter or Node.js is not installed on this machine; tell the user what to install. |
| `this CI device cannot rebuild or hot reload` | The CI simulator was started by an older mobai-ci. Start a new one. |
| `hot reload runs on devices connected to this computer and on CI devices` | The device is on another computer's MobAI. Use a device connected here or a CI simulator; that device can still install and open a build (`install_build`). |
| `state` is `stopped` with `the app crashed ...`, `iOS killed the app ...` or `the app exited, possibly a crash` | Read the crash report with `get_crash_reports` (`app`: the bundle id, `since`: `10m`). Each report has a one-line reason, the crashed thread's top frames and the path of the whole report. An empty list means the app exited without a crash report. Fix the cause, then start again. |

Only one Flutter session through MobAI's iOS device runs at a time: Flutter
keeps one `mobai-ios` device per user, and starting a session rewrites it.
