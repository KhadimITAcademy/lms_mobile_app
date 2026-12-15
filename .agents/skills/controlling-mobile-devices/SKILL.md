---
name: controlling-mobile-devices
description: Use when the user asks to interact with mobile devices, Android or iOS, such as tap, swipe, type, launch apps, take screenshots, run tests, automate workflows, observe UI, collect metrics, or any task involving a phone, tablet, simulator, or emulator. Triggers on "device", "phone", "mobile", "app", "screenshot", "tap", "swipe", "test on device", "automate", "UI tree", "accessibility", "smoke test", "onboarding", or any mobile automation task.
---

# Controlling Mobile Devices

All device interaction goes through the **MobAI MCP server**, almost always its `execute_dsl` tool. This page is enough for ordinary driving. The full reference is the MCP resource `mobai://reference/device-automation`: where this page and the reference differ, the reference is right. Read it the first time you need something this page does not make obvious (web pages, OCR, metrics, gestures beyond tap and swipe).

## Driving a device fast

Every `execute_dsl` call is a round trip. Calls, not steps, are what make a task slow and expensive.

1. **Batch.** Send every step you can already name from the screen you last saw in ONE call. The steps go in `steps` as a JSON array, not a string. A step that fails stops the script and reports why, so a wrong guess costs one call, not a wrong result.
2. **Every call answers with the screen it ended on** (its visible `ui_tree`, read once the screen is still). Do not end with `observe` or `wait_for` `"stable":true`. Add an `observe` step only to ask for something else: `"screenshot"` for a visual question (layout, colour, an image; the picture comes back in the same reply), `"compact":true`, a `"filter"`. It replaces that answer. Pass `"observe":false` when you do not need the screen.
3. **No waits between steps on the same screen, and never `delay`.** A step returns once its action is done; a result to wait for is a `wait_for` on the element it should show.
4. **After a step that opens another screen, sheet or menu, wait for the next target.** A step does not wait for its target to appear: put `{"action":"wait_for","predicate":{...}}` on the element the next step acts on. It returns as soon as that element shows.
5. **Split a batch only at unseen content:** a list or picker whose options you have not read, or a screen you cannot predict. A submit or save belongs in the same batch as the steps that fill it: with the default `on_fail` a failed step stops the script before the submit runs.

One call that fills and saves a whole profile form, after a call showed its fields (`execute_dsl` arguments):

```json
{"device_id":"<id>","steps":[
  {"action":"type","predicate":{"type":"input","text":"First name"},"text":"Lena","clear_first":true},
  {"action":"type","predicate":{"type":"input","text":"Last name"},"text":"Moreau","clear_first":true,"dismiss_keyboard":true},
  {"action":"toggle","predicate":{"type":"switch","text_contains":"Public profile"},"state":"on"},
  {"action":"scroll","direction":"down","to_element":{"predicate":{"type":"input","text":"Bio"},"fully_visible":true}},
  {"action":"type","predicate":{"type":"input","text":"Bio"},"text":"Cyclist and baker","dismiss_keyboard":true},
  {"action":"scroll","direction":"down","to_element":{"predicate":{"type":"button","text":"Save"},"fully_visible":true}},
  {"action":"tap","predicate":{"type":"button","text":"Save"}}
]}
```

## Targeting

- **Predicates, not coordinates.** `{"text":"..."}`, `{"text_contains":"..."}`, `{"accessibility_id":"..."}`, `{"type":"button"}` and combinations. A predicate is looked up when its step runs, so it survives scrolling and re-renders. Coordinates and element indexes go stale as soon as the page scrolls or the keyboard opens: never use them inside a batch. Fall back to coordinates only for an element that is in neither the tree nor OCR.
- **Switches and checkboxes:** use `toggle` with `"state":"on"` or `"off"`, not `tap`. A repeated toggle leaves the state right; a repeated tap flips it back.
- **Picker wheels** (date, time, custom pickers): `{"action":"select_picker","predicate":{"type":"PickerWheel","index":0},"value":"1815"}` turns the wheel to that row and reads it back in one step. Never swipe a wheel and pause: it spins past the row.
- **Off-screen or cut-off targets:** `{"action":"scroll","direction":"down","to_element":{"predicate":{...},"fully_visible":true}}` before acting. A control partly under a toolbar, the keyboard or the screen edge does not reliably take a tap.

## When a step fails

- **NO_MATCH** (the most common failure): read the error before retrying. It lists `candidates`. An off-screen candidate needs `scroll` with `to_element`; one on screen but not visible yet is still appearing or covered, so `wait_for` it or dismiss the keyboard or sheet over it. Empty candidates means the element is not there: observe instead of guessing another predicate.
- A failed step comes back with a debug tree, so you do not need a separate observe to see the screen.
- **`on_fail`** (per step or for the whole script): `abort` is the default and the right choice for anything that changes data. `skip` continues past the step; `retry` takes `max_retries` and `retry_delay_ms`. Never `skip` or `retry` a step that a later submit depends on, or a half-filled form gets sent.
- A warning that the screen did not change means the target may be covered or outside its hit area: observe before repeating the step.

## Claiming a device

Use `list_devices` to see connected devices. Pick a device on this computer first (a connected phone, or a simulator or emulator here). Use a CI simulator (one on another Mac, listed as a CI device) only when the user asked for one, or when nothing on this computer can run the app: one on a GitHub or sandbox Mac costs the user.

Claim a device before you drive it, and pick one nobody else holds: `claim_device`, then `release_device` when you are done. Working in an App Builder chat (`$MOBAI_CLAIM_OWNER` is set, or the chat's first message names your claim owner)? Pass that owner as `owner` on `claim_device` and your claims show in the chat; from the shell, claim with `POST $MOBAI_API_URL/api/v1/devices/claim` and `{"device": "<id>", "owner": "<your claim owner>"}`, then send the returned `leaseToken` as `X-Lease-Token`.

## App logs and crashes

When the screen does not say why something happened, read what the app logged: `get_app_logs` with `process` set to the app's executable name (iOS) or package (Android). Call it once, act, call it again for the lines logged meanwhile, or pass `wait_for` to wait for a line. It returns only the app's own lines by default (`own: false` adds the system frameworks' too). For an app that quit, `get_crash_reports`.

## For test script generation

- Read `mobai://reference/testing` for workflow, rules, and .mob script syntax
- Use `test_get_active` to find the current test project and cases
- Use `test_*` tools to read and modify .mob test scripts
