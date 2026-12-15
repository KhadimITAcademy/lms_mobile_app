---
name: fixing-ci-failures
description: Read, re-run and fix a MobAI App Builder app's CI runs on GitHub Actions through MobAI's mobai-apps tools, without the gh CLI or a GitHub token. Covers listing the latest runs and how each ended, reading a failed run's job logs, reproducing the failure on a local device with MobAI, starting CI on a branch after a fix is pushed, re-running only the failed jobs, and waiting for a run to finish. Use when asked to fix, debug or investigate a failing CI run, a red GitHub Actions check, "CI is failing", "why did the tests fail on GitHub", to re-run CI, or to check whether a fix passes on CI.
---

# Fixing CI failures in an App Builder app

App Builder, inside the MobAI desktop app, runs the app's tests on GitHub
Actions (the `mobai-tests.yml` workflow) and holds the GitHub sign-in. You
read and start runs with MobAI's `mobai-apps` tools. You never need `gh` or a
token. In a chat MobAI started the tools work on this App, so leave `app` out.

Without the mobai-apps server, the same calls are HTTP routes under
`$MOBAI_API_URL/api/v1/apps/$MOBAI_APP_ID`, for example
`curl -s "$MOBAI_API_URL/api/v1/apps/$MOBAI_APP_ID/ci/runs"`.

## Tools

| What | Call |
|---|---|
| Latest runs, newest first | `list_ci_runs` |
| A run's failed jobs' logs (plain text) | `get_ci_run_log` with `{"run_id": <id>}` |
| One job's log, failed or not | `get_ci_run_log` with `{"run_id": <id>, "job": "ios"}` |
| Run CI on a branch now | `start_ci_run` with `{"branch": "fix-checkout"}` (no branch: the default branch) |
| Run a run's failed jobs again | `rerun_ci_run` with `{"run_id": <id>}` |
| Is CI set up | `get_setup` with `{"area": "ci"}` |

A run looks like this; `status` is `queued`, `waiting`, `in_progress` or
`completed`, and `conclusion` says how a completed one ended (`success`,
`failure`, `cancelled`, `timed_out`):

```json
{"id": 40292257032, "status": "completed", "conclusion": "failure",
 "branch": "main", "event": "push", "url": "https://github.com/acme/shelf/actions/runs/40292257032",
 "startedAt": "2026-10-26T08:26:20Z"}
```

## Fixing a failed run

1. **Read the log.** Call `get_ci_run_log`, save it to `/tmp/ci.log`, then
   search it: the test runner prints `FAIL <test>` with the failing line and
   step, and a summary like `0 passed, 2 failed`. Logs are long, so grep them
   instead of reading them whole.
2. **Reproduce it on a device here.** Claim a simulator or emulator, run the
   failing test with MobAI and watch where it stops. A failure that does not
   happen here usually comes from CI's slower machines (a wait that is too
   short) or from code that is on the branch but not in this folder: compare
   with `git log` and `git status`.

   The iOS job also runs on a slimmed simulator (`--slim auto`): services the
   app does not link or declare are turned off. Its log lists what was kept
   (`grep 'slim auto' /tmp/ci.log`). A failure only CI's iOS job has, at a
   step that needs a system service (photo library, contacts, App Store,
   Safari, maps), can come from that: when the service is not in the list,
   tell the user which one is missing and that the iOS job's `--slim auto`
   turned it off.

   A run that stops with `--slim auto: <App>.app is not signed` built the iOS
   app with code signing off, so its entitlements could not be read. Fix the
   build, not the slimming: in `mobai.json`'s iOS build command
   (`build.ios.simulatorRelease`, Flutter's `build.ios.debug`), remove
   `CODE_SIGNING_ALLOWED=NO` or `--no-codesign`. When the project turns
   signing off itself, add `CODE_SIGNING_ALLOWED=YES CODE_SIGN_IDENTITY=-
   CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER=`
   to the xcodebuild command: it signs to run locally, with no Apple account.
   Do not remove `--slim auto` unless the user asks.

   An Expo app's jobs skip the native build when only JavaScript changed:
   they put the new JavaScript into the app an earlier run built (the log
   shows `repack-app`), so the native side is that earlier run's. When such a
   run fails in a way that looks native (a native module missing, a crash at
   launch) and the build here does not, tell the user. A change to any native
   file makes the next run build in full.
3. **Fix the cause**, in the app or in the test, and run the test on the
   device until it passes. Never weaken an assertion just to make it pass.
4. **Hand it back.** Say what failed, why, and what you changed. Do not
   commit or push unless the user asked; App Builder offers them that.

## Checking a fix on CI

Only after the fix is pushed (CI runs what is on GitHub, not this folder),
call `start_ci_run` with `{"branch": "fix-checkout"}`.

The new run shows in `list_ci_runs` within seconds. A run takes several
minutes; check every 30 seconds or so until it is `completed`, then read its
`conclusion`, and its log if it failed.

For a failure that looks flaky (a timeout, a runner problem), run only the
failed jobs again instead of the whole workflow: `rerun_ci_run` with
`{"run_id": <id>}`.

## Rules

- Never ask for a GitHub token and never use one; MobAI holds the sign-in.
- Do not edit `.github/workflows/mobai-tests.yml` to make a run pass. App
  Builder set it up; if the workflow itself is wrong, say so.
- The tool's error carries the reason (CI not set up, GitHub not connected,
  no failed job in the run). Pass it on instead of retrying.
