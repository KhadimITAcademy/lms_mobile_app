---
name: building-ios-apps
description: Build, sign and run the iOS side of a MobAI App Builder app through MobAI's mobai-apps tools, on macOS, Windows or Linux. Covers where iPhone builds run (this Mac's Xcode, one of the user's Macs, a sandbox Mac, a GitHub Mac), the build kinds (simulator, device, development, store, unsigned), installing on an iPhone with the signing the user picked, CI simulators on the App's runners (picking the runner and the simulator model, what each costs), and fixing failed iOS builds. Use when asked to build the iOS app, make an IPA, run or install it on an iPhone or a simulator, start a CI simulator, "build for iPhone from Windows", "which Mac does this build on", "use the iPad simulator", or anything about iOS builds in App Builder. For TestFlight uploads use releasing-mobile-apps, for setting up signing setting-up-mobile-apps.
---

# Building iOS apps

App Builder builds iOS for you, wherever the build runs. You drive it with
MobAI's `mobai-apps` tools. In a chat MobAI started they work on this App and
its folder, so leave `app` out. A refusal comes back as the tool's error with
App Builder's own sentence.

Without the mobai-apps server, the same calls are HTTP routes under
`$MOBAI_API_URL/api/v1/apps/$MOBAI_APP_ID`, for example
`curl -s -X POST "$MOBAI_API_URL/api/v1/apps/$MOBAI_APP_ID/builds" -d '{"platform":"ios","kind":"device"}'`.

## Step 1: where builds run

Call `get_app` and read `ios`:

| `ios.buildsOn` | iPhone builds run | Simulator builds |
|---|---|---|
| `xcode` | with Xcode on this Mac | on this Mac |
| `mac` | on the user's Mac named in `ios.mac` (their own, one over SSH, or a sandbox Mac) | on this Mac when it has Xcode, else a CI simulator |
| `github` | on a GitHub-hosted Mac, on the user's Actions minutes | on this Mac when it has Xcode, else a CI simulator |
| `none` | nowhere yet: a build answers with every place and its id. Ask the user where, then build with `"runner"` set to that id | as above |

`ios.kinds` lists the kinds this App can build now, and `ios.ready` with
`ios.message` says what is missing. The user picks the place in MobAI; you
never change it.

Only when `buildsOn` is `xcode` is Xcode on this computer. Anywhere else,
never run `xcodebuild`, `xcrun` or `simctl` yourself: build with
`start_build`. When Xcode's own MCP tools are there, use them to check that
code compiles and to run Xcode tests. A build that installs on a device or
ships still goes through `start_build`.

## Step 2: the kind

| Kind | What it is | mobai.json entry |
|---|---|---|
| `simulator` | Debug `.app` for a simulator on this Mac | `build.ios.debug` |
| `simulator-release` | Release `.app` for a simulator on this Mac (not Flutter: it builds only Debug for simulators) | `build.ios.simulatorRelease` |
| `device` | Debug build for the user's iPhones, signed for them; what hot reload attaches to | `build.ios.device` |
| `development` | Release build for the user's iPhones | `build.ios.release` |
| `store` | App Store build, for TestFlight | `build.ios.release` |
| `unsigned` | iPhone build with no signing (not on a Mac with Xcode), signed on this computer when it is installed | the iPhone command, run without signing |
| `ci-simulator` | not a build: a simulator on one of the App's runners, built from your folder (step 5) | `build.ios.debug` or `simulatorRelease` |

Every build runs the `mobai.json` command for its kind, the same one CI and
the user's other Macs run. Keep them right when you change how the app
builds: the setting-up-mobile-apps skill has the format and the check.

## Step 3: signing

iPhone builds are signed with the method the user picked in MobAI's iPhone
signing: their own files, the App Store Connect key, or their Apple ID.
Add `"signing": "files"`, `"key"` or `"appleid"` to `start_build` to use
another for one build. With `"appleid"` the build comes back unsigned and
`install_build` signs it for that iPhone with the Apple ID saved on this
computer. When nothing is set up, `run_setup` with
`{"area": "signing", "target": "ios", "options": {"type": "development"}}`
sets it up (setting-up-mobile-apps has the rest). Never put signing in the
project or in `mobai.json`.

## Step 4: build, then install

1. `start_build` with `{"platform": "ios", "kind": "device"}` (or `"simulator"`)
2. `get_active_build`: call it every 15 to 30 s until `phase` is `done`, `failed` or `cancelled`
3. `list_builds`: newest first, take its id
4. Claim the device (the controlling-mobile-devices skill), then
   `install_build` with `{"build_id": "<build id>", "device_id": "<device id>", "lease_token": "<leaseToken>"}`

Working in a git worktree of the App, add `"dir": "<absolute path of the
worktree>"` to a build that runs on this Mac, so it builds your code. A build
on another Mac gets your folder as it is, worktree included.

`run_build` installs and opens in one call, with hot reload for a Debug
Flutter or React Native build, and for a native app's `simulator` build. `run_on_device` with
`{"device_id": "<device id>", "configuration": "debug"}` does all of it,
build included, as MobAI's Run button does: it picks the kind for the device
and `get_device_run` follows it (`building`, `installing`, then `running` or
`failed`). Without `configuration` it builds what the user picked in Run's
Debug / Release switch (`runConfiguration` in `get_app`).

A GitHub or runner iPhone build whose profile does not list the iPhone, or
runs out within 12 hours, is signed again for it at install. You do nothing.

## Step 5: CI simulators and runners

A CI simulator is an iPhone or iPad simulator on one of the App's runners,
running a build of your folder, which joins MobAI's devices once it is up.
Use one when this computer has no simulator (no Xcode), or when the user
asks for one. It is slimmed by the runner: never manage it with simslim.

1. `list_runners`: each runner's `kind`, `state`, room (`capacity.free`), the
   simulators it `offers`, `github.offers` for GitHub Macs, and `plan`, where
   a new CI simulator would go.
2. Check the cost before you start:
   - `kind` `mac`, `ssh` or `self-hosted` (the user's own Macs): free, no asking.
   - `kind` `sandbox`, or `plan.start` with a `plan.provider` (a new sandbox
     would be made or started): a sandbox Mac its provider bills to the
     user. Ask first, naming the provider (`plan.providerName`). With their
     yes, start with the provider as the runner (`"runner": "namespace"`,
     `plan.provider`); without a runner such a start is refused.
   - `plan.new` (a new GitHub Mac): the user's GitHub Actions minutes. Ask
     first and say so. `plan.constantBusy` says why: the user's own Macs are
     full or off, so starting one of them is the free choice to offer.
     `plan.full` names a GitHub Mac up with no room (every one is full): on
     a private repository the start is refused, listing each runner's load,
     until the user picks another GitHub Mac (`"runner": "new"`) or a full
     one anyway (`"runner": "<its id>"` with `"force": true`, which can slow
     what runs there). Only simulators take a runner's slots: an iPhone
     build goes to the least loaded GitHub Mac up and never starts another.
   Never start a sandbox Mac or a new GitHub Mac without the user's yes in
   this chat.
3. `start_build` with `{"platform": "ios", "kind": "ci-simulator"}`. Add
   `"runner": "<id>"` to pick a runner (`"new"` for a new GitHub Mac),
   `"simulator": {"model": "iPhone 17", "os": "26.4"}` for a model (one the
   place does not offer yet is added to its list, so the user sees it in
   the Run list), and `"no_rebuild": true` to start on your workspace's last build
   there (changed native dependencies need the build, so leave it out then).
4. Wait for it to join. A new GitHub Mac takes 3 to 6 minutes, a Mac that
   is already up about one. `get_app` answers `{"app": {..., "ciSim": {...}}}`:
   the session is `app.ciSim` (your folder's newest; every one is in
   `app.ciSims`, matched by the `id` the start answered), never a top-level
   `ciSim`. It is ready when `deviceId` is set: `status` turns `running`
   before the simulator has booted. `ended`, `cancelled` or `failed` stop
   the wait, with the reason in `message`. Check with `get_app` every 30
   seconds or so, a short call each time, never one call that waits
   minutes. From a shell, this loop ends on its own (run it in the
   background if your shell tool times out sooner):

   ```sh
   until s=$(curl -s "$MOBAI_API_URL/api/v1/apps/$MOBAI_APP_ID" | python3 -c 'import json,sys
   c=json.load(sys.stdin)["app"].get("ciSim") or {}
   print(c.get("status",""), c.get("deviceId",""), c.get("message",""))'); case "$s" in *" ci-"*|ended*|cancelled*|failed*) true;; *) false;; esac; do sleep 20; done; echo "$s"
   ```

   Then claim the device by that `deviceId`.
5. `stop_ci_simulator` when you are done, with its `device_id`, or the
   start's `id` while it is still starting. Without either it closes
   every one your folder started.

The simulator closes 5 minutes after its last use. Stopping a simulator or
cancelling a build never stops its runner: a GitHub Mac ends 2 minutes after
its last simulator or build, a sandbox Mac a few minutes after. Runners are
shared by every build, simulator and agent of the App, so leave them be.
`stop_runner` with `{"runner": "<id>"}` ends one now (a sandbox is deleted),
with everything on it: only when the user asks, and only after
`list_runners` shows nothing there but your own work (its `simulators`,
`workspaces`, `capacity.building`). A Mac of `kind` `mac` runs mobai-ci
runner the user started there: only they stop it, on that Mac. For later edits on a CI simulator, hot reload it or
rebuild it on its runner: the hot-reloading-mobile-apps skill has both.
Saving reloads nothing on a CI simulator: send the reload request after your
edits.

`get_runner_setup` with `{"runner": "<id>"}` (`"github"` for GitHub Macs) says
which Xcode a runner builds with and what its Mac has. `set_runner_setup`
changes its Xcode and simulators, which changes the user's Run list: ask
first. Adding a Mac is the user's, in MobAI's Runners tab.

## When a build fails

A failed build has `build.logPath` (the log's last lines, in `list_builds`)
and, when it ran on another Mac, the failed step and its first error in the
message. Read them first.

| What it says | What to do |
|---|---|
| `Ask the user where to build` | nothing is picked, or the pick cannot build now (removed, off, no Xcode). Ask the user which of the listed places, saying what a sandbox or a GitHub Mac costs, then `start_build` with `"runner"` set to its id. MobAI never picks for them, and neither do you |
| `... is not running` (with `"runner"`) | the Mac you named is off: ask the user to start it in Runners, or which other place to use |
| `another GitHub Mac would start` | every runner up is full (the message lists each one's load) and the repository is private. Ask the user: another GitHub Mac (more Actions minutes, `"runner": "new"`), or a full one anyway (`"runner": "<its id>"` with `"force": true`), which can slow what runs there |
| no signing set up, a profile without the iPhone | set up signing (step 3), then build again |
| `cannot pick a simulator or an Xcode yet` | that runner's mobai-ci is older: tell the user, or start without `simulator` |
| `a build of this app is already running` | wait for `get_active_build` to reach `done`, `failed` or `cancelled` |
| a command or a missing `.app`/`.ipa` | the `mobai.json` entry for the kind is wrong: fix it (setting-up-mobile-apps) |
| `the developer is not trusted` on the iPhone | the user trusts it in Settings > General > VPN & Device Management |

## Do not

- Do not run `xcodebuild` while App Builder builds the same project: two
  builds fight over the same outputs.
- Do not add build-speed settings (`ARCHS`, compile caches,
  `XCODE_XCCONFIG_FILE`) to a `mobai.json` command. MobAI adds its own.
- Do not change the bundle identifier to make signing work. It is the app's
  identity on the App Store.
