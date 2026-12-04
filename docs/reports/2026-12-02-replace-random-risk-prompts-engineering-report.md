# Dice Expedition Controls and risk forecast removal

Engineering handoff · December 2, 2026

## 1. Executive overview

The November 26 release simplified the live Dice Expedition HUD. It removed the Mine/Farm Risk preview, numeric Exit return estimates, and boss advance forecasts. It added an in-match **Controls** reference and kept the information players needed to act, including Energy costs, draw counts, and resolved outcomes. The chat implemented and tested these changes in Godot, then deployed the Web export to the public game and the local Docker game.

The first Web rollout served the new package at the origin while the browser still displayed the old HUD. A second rollout gave the game package a content-derived filename and made the public origin require cache revalidation. A fresh match on the public site then displayed Controls, and Escape closed it.

The user subsequently raised camera input under menus, remaining area information, mining visibility, 3D cards, the large sidebar, and randomized site placement. That turn ended at the user's **stop** instruction after read-only inspection. The current workspace contains later implementations of these areas. Treat the November 26 sidebar and modal behavior as historical release evidence and use the current sources when changing the game.

## 2. Scope and source coverage

The source is the Codex chat **Replace random risk prompts**, ID `01a219c3-e0a5-7d30-b3ef-9213c9fc44d3`. The Codex history lookup returned the five preceding turns and this December 2 report request, with no remaining turn or item cursor. The preceding turns cover November 26 in America/Chicago. They comprise the initial design, implementation, deployment, interrupted feedback investigation, and stop acknowledgment.

The report uses the visible conversation, user selections, available command outputs, browser observations, and current source and documentation. Some tool outputs in the retained history are truncated, and the original temporary captures and logs checked for this report were absent. No full independent copy of those artifacts was available. Other chats were excluded as sources of decisions. Later work is identified from the current workspace and status records, and the relevant portions of the current implementation were checked directly.

The [GDD](../GDD.md) governs confirmed gameplay. The [architecture](../ARCHITECTURE.md) documents simulation ownership and command conventions. This report records the release and subsequent observations.

## 3. Requirements and constraints

| Status | Requirement or decision |
| --- | --- |
| User request and selection | Replace intrusive live risk guidance with a **Controls** button and remove the Mine/Farm preview, boss forecasts, and Exit estimates. |
| Approved plan | Place Controls beside the sidebar title. Explain play and camera input. Retain action costs, draw counts, factual board status, and actual outcomes. Preserve analytical odds in Setup & Balance. |
| Approved historical dialog behavior | Close with **Close** or **Escape** and return focus to the opener. Pause bots and block board and camera input while open. Disable entry during action playback. |
| Deployment request | Apply the update to the local game and the public website. Preserve the local Balance Lab's study storage. |
| Subsequent feedback | The player wanted camera controls usable with menus open, less area preview information, obvious mining cues, 3D board-side draws, a smaller or relocated turn panel, and randomized mine, farm, and shop placement within a distribution. This superseded the original camera-blocking preference. |
| Interrupted work | This chat reached no approved distribution or layout design in the follow-up. The user stopped the investigation before edits or deployment. The current GDD documents later choices. |

The project requires typed GDScript and Godot 4.7.2, simulation-owned gameplay, deterministic seeded randomness, and atomic rejection of illegal actions. The original release stayed in presentation and Web packaging. It required no gameplay rule changes, save migration, or new runtime dependency.

## 4. Work completed in this chat

### Match HUD and Controls

- Removed the **Risk preview** toggle and its starting-deck monster probability, Energy-before-combat, and return hints. Replaced the preview row with a read-only action summary such as **Farm · 2 Energy · 1 card**. The glowing zone deck remained the draw action.
- Removed the dedicated Exit distance and minimum-Energy line. Hovering the Exit continued to identify its banking function. Mine/Farm hover still showed configured **Treasure worth X–Y** in this release. The explicit preview toggle and this area hover copy were separate paths.
- Removed upcoming boss notices and advance odds from the round display and the advance threshold from the activity feed. Kept the current boss zone, boss marker, actual die roll, and collapse outcome. A resolved log entry took the form **Boss rolls 5 · Zone 3 collapses.**
- In `dice_expedition_screen.gd`, `_build_controls_dialog()` created a themed reference with Play and Camera groups. The original dialog used an exclusive `AcceptDialog`. Its visibility fed camera blocking and the bot update guard. A gameplay submission guard also covered a click already queued when the dialog opened.
- Updated the existing screen tests, root README, GDD, and status record alongside the presentation changes.

### Web rollout and cache handling

- Rebuilt and recreated Compose services `game-web` and `age-of-collapse`. The former served the public Nginx origin at port 8781. The latter served the private Balance Lab and game at port 8765, including `/play/`. The public lab and Cloudflare connector stayed running, and the private studies volume remained mounted.
- Matched package bytes across public HTTPS, the local public origin, and the private local game. A click-through showed that matching HTTP bytes alone were insufficient evidence of what the browser had loaded. The cached browser match lacked Controls and still displayed the old Exit hint after a reload.
- Changed the historical Docker build to derive a 16-character SHA-256 prefix from `index.pck`, add a versioned package name, and update Godot's generated `GODOT_CONFIG.mainPack` and file-size metadata. That implementation retained `index.pck` alongside the new filename. Nginx added `Cache-Control: no-cache` so a reload could revalidate the loader. The rollout documentation recorded how to update both game services.

## 5. Architecture and interfaces

`DiceExpeditionScreen` builds controls from match snapshots and legal actions. It sends `submit({actor, revision, action})` and animates accepted events. `DiceExpeditionMatch` owns the authoritative turn state, deck order, RNG streams, and replay journal. Forecast removal changed presentation. Bot forecasts and Setup & Balance odds use their existing data. The Controls dialog had no gameplay command and preserved serialized state across opening and closing.

The November Web deployment used the same Godot export in both images. Godot's loader selected the package by `mainPack`. Changing that URL by package content let the browser distinguish releases at the same site address. The existing private server accepted filenames beginning with `index.`, so the versioned pack required no Python handler change.

The current implementation uses [the Web packaging helper](../../tools/package_web.py) from the Docker build. It independently versions the game pack and the engine group, rewrites the boot asset and loader references, creates gzip sidecars, and removes the duplicate unversioned assets. Nginx revalidates the loader and grants immutable caching to hashed files. Use the helper and current deployment configuration for future releases.

## 6. Decisions and alternatives

- The project chose an on-demand reference over a permanently visible or expandable sidebar block. The original requirements favored less HUD clutter and preserved access to brief instructions during a match.
- Forecast and rule feedback were treated differently. Draw availability, cost, and count help perform the action. Actual boss rolls and collapse outcomes explain a state change. Prediction and tuning detail remained available through the appropriate subsystem.
- The November modal blocked camera input intentionally under the approved plan. Its scope turned out to conflict with the user's later play experience. The current code separates camera handling from gameplay click blocking and preserves typing in text fields.
- The first deployment's HTTP-only package check could verify the server's bytes. The browser check revealed the stale client behavior. Content-derived URLs and a revalidated loader addressed both layers for this release.

## 7. Verification and evidence

| Check | Observed during this chat |
| --- | --- |
| Repository validator | `sh tools/validate.sh` passed on `4.7.2.stable.official.ed1daf0bf` after implementation and again after the final Web rollout. The first sandboxed attempt failed during import because macOS certificate access and editor-settings writes were denied. |
| Native screen tests | Passed the one-card Farm and draw sequence, resolved boss feedback, Controls focus restoration and gameplay guards, and paused bot turns while Controls was open. |
| Rendered native interaction | At 1152×720 and 1920×1080, inspected the HUD and dialog, opened by click, dismissed with Escape, confirmed focus returned, and clicked a valid tile to submit the next move. An initial 1920×1080 probe printed an ObjectDB shutdown warning. Rerunning both probes with explicit scene disposal passed without it. |
| Initial Web rollout | Both images built and their three HTTP paths served matching package bytes. The isolated headless Chrome attempt did not provide usable confirmation. The in-app browser reached a match and reproduced the old HUD after reload. |
| Final Web rollout | Public HTTPS, the local public origin, and the local Docker game served `index.57fb5212e909f76c.pck` with SHA-256 `57fb5212e909f76cb950e3c329f0599564958bc4b495c35676cfc79741918acb`. Public HTTP returned `Cache-Control: no-cache`; both Balance Lab pages returned HTTP 200. |
| Final public browser | Started a solo match, began a turn, opened Controls, read the Play and Camera sections, and closed it with Escape. The local Docker URL was verified by package checksum. The browser flow was performed on the public site. |

While preparing this report, the source history was queried again and the current repository, direction of Git state, tests, project status, game input routing, generator, and packaging helper were inspected. The validator, fresh browser play, and live service probes were not rerun for the report. Test outcomes for the wider December 1 deployment are cited as project status records below.

## 8. Current state and delivery

The checkout reports **No commits yet on main**, with no tracked files and an empty index. The changes exist on disk and the November images were built from that workspace. There is no commit SHA to associate with this release. Container image IDs and package hashes identify deployable content independently of Git.

The November 26 package above is a release identifier. The latest public deployment recorded in [Status](../STATUS.md) is December 1, with `index.fea28b14a93cf22e.pck` and `index.engine.de495cbc9eb2ae94.wasm`. That record reports a web-only game update that preserved the already running multiplayer and lab services. Live December 2 deployment identity was not independently checked for this report.

Later source inspection shows the following material differences from November 26:

- A bottom action bar holds turn actions, while Details contains hand, standings, and log. Controls is reached through the in-match Menu. A custom input path handles camera movement over exposed board space and during playback. Text entry retains editing keys. Dialogs independently block gameplay actions.
- The board shows one clickable 3D stack per zone, with a highlighted site and deck when Draw is legal. A contextual Draw action displays cost and draw count. The current status records that committed human cards flip beside the stack and bot draws stay face down. Tile hover no longer has the former Treasure value estimate.
- `DiceExpeditionBoard.generate(seed)` generates the quick-start layout with an independent RNG. Per zone it rolls 2, 3, or 4 mines at 50%, 35%, or 15%, and 1 or 2 farms at 75% or 25%. It places one underground shop per zone, keeps the Surface Exit and gates fixed, and guarantees a nearby farm. Saved matches restore the recorded layout. Setup previews a generated seed and still supports custom and fixed layouts.

These are later project changes. The stopped turn in this chat performed no part of their implementation.

## 9. Known issues and remaining work

- The exact “risk preview for each area” seen by the user was never reproduced in this chat. At that point the hover still printed Treasure value ranges, and Setup & Balance still exposed explicit odds for tuning. The current screen test covers Farm hover without the old estimate. If the report recurs, distinguish in-match hover, setup analytics, and an older browser build using the user's actual interaction.
- Camera scope now has a deliberate boundary. Keyboard motion works under in-match overlays except when editing text. Mouse orbit and wheel zoom start over exposed board space, and modal content keeps its pointer input. Current source inspection establishes this behavior. A current browser usability check would establish whether it satisfies the original feedback at the user's viewport.
- The historical handoff has no committed revision or retained local screenshots. No additional feature work or fresh deployment was authorized or performed by the report request.

## 10. Engineer continuation guide

1. Start with the current GDD, architecture, and status. Use `DiceExpeditionScreen._input()`, `_sync_board_input()`, and `DiceExpeditionView.handle_camera_input()` for overlay and camera issues. Reproduce on a fresh match and record the menu, focused control, binding, viewport, and package filename.
2. For mining, exercise a usable Mine, a Farm with one card left, and an unavailable site. Check the stack and action-bar cue, one legal command per input, cost and draw count, the adjacent reveal, and privacy through local handoff or a bot turn.
3. For generation, begin with `DiceExpeditionBoard.generate()` and `_test_generated_boards()`. Check same-seed layout equality, site distribution, reachability, RNG independence, and exact save/restore before changing placement rules.
4. Run `sh tools/validate.sh` and a windowed Compatibility pass at 1152×720 and 1920×1080 for presentation changes. Include a narrow-width action-bar check when changing the HUD.
5. For a separately authorized release, follow the current Cloudflare runbook. Compare the loader's actual `mainPack`, response headers, and package bytes across affected origins. Play a fresh public match to confirm the visible result. Check the current status and service dependencies before restarting any service, especially multiplayer rooms held in memory.

## 11. Evidence index

| Reference | Use |
| --- | --- |
| [Current Dice Expedition screen](../../game/presentation/dice_expedition_screen.gd) and [board view](../../game/presentation/dice_expedition_view.gd) | HUD, control routing, game actions, and presentation entry points |
| [Board generator](../../game/simulation/dice_expedition_board.gd) and [match simulation](../../game/simulation/dice_expedition_match.gd) | Site placement, validated commands, and saved layout |
| [Screen suite](../../tests/test_dice_expedition_screen.gd), [rules suite](../../tests/test_dice_expedition.gd), and [validator](../../tools/validate.sh) | Current acceptance coverage |
| [Docker build](../../Dockerfile), [Web packaging helper](../../tools/package_web.py), [Nginx config](../../deploy/cloudflare/game.conf), and [deployment runbook](../../deploy/cloudflare/README.md) | Build and delivery |
| [Project status](../STATUS.md) | Previous Controls and sidebar release, later board-side cards and maps, and December 1 deployment records |
| [Public game](https://play.dalioprojects.com/) and [local game](http://localhost:8765/play/) | Browser verification targets |
| Historical temporary paths `/tmp/aoc-controls.cW8yLZ/` and `/tmp/aoc-live-controls.MORd1n/` | November native captures, Web build, validator, and probe logs. Sampled files were unavailable when preparing this report. |
