# First start and join — resumed verification, December 7, 2026

> Predeployment record. The user subsequently authorized the
> [public deployment](../deployment/README.md); the evidence below is retained.

Implemented and staged locally. No live service was deployed or restarted.
The Docker default remains the official template; the custom JSPI engine is
opt-in. The original paused checkpoint is retained as historical evidence.

## Behavior

Local start/load and the first online projection share a staged web preparation
path. It draws the preparing notice, builds the board, populates setup, refreshes
presentation and waits for the first game frame. Input and bot work remain locked
until completion; incoming socket packets stay buffered instead of starting a
second build. Native entry keeps its synchronous API. The native regression
checks that staged construction preserves the serialized match and RNG.

The shell exposes a separate match-readiness timeline, extends slow notices and
optional Retry to match entry, allows late success and recovers from WASM traps
after the menu. The custom engine yields at registration/script-load checkpoints
and shader waits. Its browser scene callbacks use FIFO deferred delivery so they
cannot reenter a suspended renderer or invert mouse press/release ordering.
Audio resume remains immediate. Save formats, rules and network protocols did
not change.

## Browser evidence

These are local headless-browser samples, not physical-device certification.
The task budget includes initial loading and first match entry, rather than
stopping when the menu appears. Captures were opened and inspected.

| Check | CPU throttle | Longest task through entry | Result |
| --- | --- | --- | --- |
| Five-seat local first start | 4× | 921 ms | First board drawn |
| Saved-match first entry, two fresh profiles | 4× | 894 / 897 ms | Board, encounter and roll drawn |
| Real first online join, two fresh profiles | 4× | 895 / 910 ms | Two-seat room started; joined player active |
| Exact final source: local / real join | 4× | 896 / 898 ms | First boards drawn; local context-loss Retry passed |
| Parallel shader extension absent | 1× | 275 ms | Board, encounter and roll drawn |
| JSPI absent: official fallback | 1× | 1128 ms | Local save/roll and context-loss Retry passed |
| Default official-template local / join | 1× | 1116 / 1141 ms | Both first-entry paths passed; local Retry passed |
| Firefox JSPI | Unthrottled | Not measured | Cold/warm menu and first five-seat board after warm visit passed |

The final custom samples have no unexpected JS/engine exceptions. Their menus
still take about 6.1–6.3 seconds on the simulated slow CPU; first match entry adds
roughly 2.9–4.7 seconds in the review matrix. This improves responsiveness, not
every total loading-time measurement. The compatibility engine still performs
synchronous work and does not meet the one-second task target in these samples.

See [verification.json](verification.json) and the raw named JSON reports for
phase/resource/error data. `final-source-*` checks use the final review image;
the larger `review-*` matrix preceded the final input-lock predicate adjustment.
The same custom engine artifact is used by both. The final source smoke checks
repeat both entry routes after that adjustment. `image.json` identifies the
review image and `custom-template-manifest.json` identifies the opt-in engine.

## Rejected intermediate results

The old custom engine reproduced a one-seat saved-match crash under 4× CPU
throttling (LocalVector bounds failure). Deferring only some input or suppressing
input flushes was insufficient: it could lose a release or invert input order.
The final engine queues browser scene events in FIFO order. The save fixture now
loads and rolls correctly in the inspected captures.

One later repeat reached the board but failed the strict task budget at 1023 ms
during registration; see rejected-registration-budget.json. Profiling traced that
to scene registration plus adjacent setup. The web platform now honors the
engine's existing registration yield checkpoints. Final review samples passed
the configured one-second budget.

Early extension-absence checks hit Chrome view-capture failures, including a
CDP timeout. Compositor-surface capture worked; the completed extension-absence
flow has an inspected combat roll. Those failed probes were not counted as passes.

## Repository and transport checks

`sh tools/validate.sh` passed on pinned Godot 4.7.2, including staged construction,
render recovery, all simulation/UI checks, three packaging tests and the Node
startup controller suite. See [validation.log](validation.log).
The isolated dedicated server passed two- and five-player transport tests with
seat resume, rejected commands and full match completion; see
[online-transport.log](online-transport.log).

The custom template was incrementally rebuilt, accepted by V8 and exercised in
Chrome/Firefox. Patched files were checked against the pinned pristine archive
plus startup.patch; see patch-verification.log. A full fresh-source rebuild was
not repeated during this resumed iteration. Build inputs, checksums and recipe
remain in tools/web_engine; ignored local build outputs remain in builds/web-engine.
The diagnostic symbol map is excluded from the distributed WASM.

## Remaining coverage and release boundary

The actual browser Wait/Exit dialog was not reproduced. Safari, affected physical
computers and Windows/Linux browser runs were not performed. Firefox online
joining, mobile virtual-keyboard/fullscreen gestures and a full browser-driven
online match were not verified in this iteration. Native transport checks do not
substitute for those browser/device checks. Individual GPU driver calls can still
block, especially on the official fallback. No universal all-OS fix is claimed.

Temporary test services are stopped after verification; images and evidence are
retained for review. Do not treat a successful template build as a public rollout.
