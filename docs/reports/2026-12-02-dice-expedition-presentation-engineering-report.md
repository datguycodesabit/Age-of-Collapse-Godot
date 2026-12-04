# Dice Expedition presentation engineering handoff

Prepared December 2, 2026 (America/Chicago).

## 1. Executive overview

This chat made three changes to the Godot Dice Expedition presentation. It corrected the cave background intersecting the playable map and side walkways, replaced a horizontal scrolling action strip with a compact bar of contextual action slots, and made the upward face of each combat die the visible starting point for the comparison. Both implementation turns finished with a passing Godot validator and windowed checks recorded in their tool output.

The current workspace still contains the clearance fix, the wrapping action bar, and the physical die highlight. Subsequent work moved inventory actions into an equipment strip and replaced the original opposed-roll text rows with numbers that lift off the dice and absorb modifiers. An engineer continuing today should use those current interfaces. The versioned [GDD](../GDD.md) remains the implementation reference for gameplay requirements.

## 2. Scope and source coverage

The source Codex chat is **Fix map clipping and action bar**, ID `01a21b0c-e0c3-7b12-b05d-11c8fb22d374`. The two implementation requests occurred on November 26, 2026 in America/Chicago (November 27 UTC). The December 2 turn requested this report. The Codex history API returned three turns and no additional turn or item cursors. Both earlier user messages, the assistant's implementation summaries, the relevant tool results and edits, and the pasted report instructions were available for review. Some long tool outputs are bounded previews. The report distinguishes retained output from the complete logs and PNGs that once lived in the temporary directory.

Report-time inspection covered the current GDD, architecture, implementation plan, status, decision record, project instructions, relevant source and tests, and Git status. The workspace contains later work from beyond these implementation turns. Shared files and status entries establish the current implementation or record later project claims. They do not provide a Git history identifying which exact lines shipped in each package.

## 3. Requirements and constraints

| Classification | Requirement or decision |
| --- | --- |
| Explicit first request | Fix the map clipping into the backgrounds and give the action bar the efficiency and visual interest of a Baldur's Gate 3–style bar. |
| Explicit follow-up | Make it obvious that the top of each rolled die supplies the value used in the comparison. |
| Presentation decisions | Use original project pixel icons, group contextual actions by type, keep Energy and the turn control in dedicated positions, and show the highlighted raw faces before combat arithmetic. |
| Working interpretation | The clipping referred to the live Dice Expedition board and its surrounding 3D cave. The style reference informed the slot layout and information hierarchy. |
| Existing project constraints | Godot 4.7.2, typed GDScript, authoritative simulation and deterministic replay. UI displays snapshots and accepted events and submits existing commands. Rejected commands preserve state and RNG. |
| Report scope | Produce one Markdown report under `docs/reports/`. The report turn authorizes documentation of the chat only. |

The follow-up clarified the visual origin of the comparison. In opposed combat, the raw upward face feeds the calculation. The player attack can include gear bonuses and the monster attack can come from its face table. The final comparison uses those attack totals. A change to which side wins, raw-face-only combat, a new roll, or a deployment was never requested in the source implementation turns.

## 4. Work completed

### Cave and board clearance

Close-up renders showed the cave floor cutting through sections of the side walkways. In [cave_view.gd](../../game/presentation/cave_view.gd), `CaveView.rebuild(map, dungeon)` derives the Dice Expedition floor datum from `map.bounds.position.y - 0.85`, expands the chamber's horizontal scale from 0.56 to 0.78, and keeps the rough dungeon floor at or below that datum. The resulting mesh is named `ChamberFloor` for inspection and tests.

The walkway tops and arch feet share a datum 0.14 units above the floor. The deck-side masonry moved from 2.4 to 3.45 units beyond the board edge, while the opposite side remains 2.4 units out. Ground formations use the board AABB's support point along the outward direction, an extra clearance margin, the rock radius and the possible lean to set a minimum placement distance. The changes are scoped to dungeon mode. The existing camera cutaway still handles rocks between the camera and the board.

### Action bar

[DiceExpeditionScreen](../../game/presentation/dice_expedition_screen.gd) replaced its scrolling action-button row with a centered `HFlowContainer`. A round and status rail holds Details and Menu. The lower row pairs the active-seat badge and Energy with contextual actions and a dedicated Begin/End Turn position. `_resize_board()` reserves the HUD's actual height by setting the board viewport's bottom offset, so a wrapped row does not cover the playable viewport.

[The local theme](../../game/presentation/dice_expedition_style.gd) supplies distinct exploration, equipment, trade and combat treatments and an original sword icon. Compact labels carry action costs, card counts or prices. Full tooltips and accessible names supply the expanded wording. The ordinary one-card farm, for example, shows **Draw** over **1 card · 2 EN** and supplies **Draw 1 card · 2 Energy** as its tooltip. Move and target selection still use highlighted tiles. Board-side deck clicks still submit the same draw command as the HUD.

The November bar included usable item actions such as Pickaxe, Shovel and potions among the contextual slots. The current `_build_panel()` also mounts [the dedicated equipment bar](../../game/presentation/dice_expedition_equipment_bar.gd). Inventory actions have since moved there. The flow container still holds available draws, shops and fights, as well as teleport cancellation where applicable.

### Combat dice

In [dice_expedition_stage_die.gd](../../game/presentation/dice_expedition_stage_die.gd), `launch()` hides the highlight during the tumble. `settle(side, result)` rotates the committed face upward and aligns an inset gold mesh with that face's local normal. Its surface sits above the body and below the tops of the pips, leaving the count readable. The die path ends at the result supplied by the accepted combat event.

The chat's version of [dice_expedition_encounter.gd](../../game/presentation/dice_expedition_encounter.gd) paused after both dice settled, displayed **Read the highlighted top faces**, and started each calculation with a fighter label such as **Top face 6**. A windowed boss example showed the player's face 6 and the boss's face 1, then displayed **6 + 4 Sword = 10** and resolved **10 − 1 = 9 damage**. The older sequential attack and rolled-counter paths also gained top-face callouts when a die is shown. Later opposed-combat work retained the gold plates and prompt and replaced the two text rows with lifted values, separately animated modifier steps, a winner or tie readout, and side reference cards.

## 5. Architecture and interfaces

- **Board and input.** The board view supplies visual terrain bounds to the chamber. Ground, picking and route legality continue to use existing project data. The cave floor and walls are scenery, while the deck props retain their separate ray-picking layer. The screen owns hover, selection, target mode and HUD layout.
- **Action ownership.** `DiceExpeditionMatch.legal_actions(actor)` supplies the allowed actions rendered as slots or markers. Callbacks ultimately submit the existing `{actor, revision, action}` contract and the screen plays the returned events. Visibility and icon order are presentation choices. The save journal, generated layout and deck order keep their existing contracts.
- **Combat ownership.** Opposed exchanges carry committed `left.die`, `right.die`, totals, signed `net`, blocked damage and remaining resources. The arena reads these values for the animation and gauge updates. Roll, Skip and Continue control playback. They do not draw another random value or spend another action. Existing legacy resolvers remain usable.
- **Compatibility.** Both changes use Godot's existing meshes, containers, signals, themes and Tween API. This chat introduced no dependency, simulation API, config, network protocol or save format change. See the current [architecture](../ARCHITECTURE.md) and decision D012 in the [decision record](../DECISIONS.md).

## 6. Decisions and alternatives

- Use the board's actual bounds for the cave floor and rock clearance. Moving the camera alone would leave the underlying intersections in the scene and could reveal them from another angle.
- Put currently legal actions directly in the bar and let them wrap as needed. The first seven-action review occupied three rows at 800×600 and two at 1152×720. Shorter labels, a narrower Teleport slot, and a smaller slot font reduced the final layout to two rows and one row, respectively. A full-description tooltip preserved the wording.
- Link the arithmetic to the physical upward face before showing bonuses or enemy conversion. The original opposed-roll comparison already used committed totals. The brief reveal and face highlight made their inputs legible without changing the resolver.

## 7. Verification and evidence

### During the implementation turns

| Check | Result in retained chat output |
| --- | --- |
| Full validator on the final map and action bar | `sh tools/validate.sh` passed on `4.7.2.stable.official.ed1daf0bf`. The Dice Expedition screen suite checked that the highest cave-floor mesh point is below the lowest terrain bound. Existing coverage exercised board and stack clicks, farm draws, and playback. |
| Windowed map and bar | Compatibility rendering on Apple M5. The oblique overview, orbit close-up and top-down views were captured at 800×600, 1152×720 and 1920×1080. Seven actions occupied two rows and a 153 px dock at 800×600, and one row and a 106 px dock at the two wider sizes. Assertions checked slot containment and matching viewport/dock edges. The trade/combat fixture at 1152×720 clicked Buy Sword and recorded exactly one purchase. All ten final captures passed nonuniform-image checks. |
| Full validator on the final dice change | `sh tools/validate.sh` passed on the same pinned build. The screen test checked that highlights are hidden in flight, both highlight normals point up on landing, the displayed values match the committed dice, Shield and the losing gauge resolve correctly, and playback preserves serialized match state. |
| Windowed combat | Captured the top-face and total stages of a committed boss exchange at 1152×720 and 1920×1080. Four PNGs passed image checks. The retained chat shows visual inspection of both 1152×720 stages. |

An initial sandboxed window launch exited 134 without output. The first sandboxed validator stopped at import on macOS certificate and editor-settings access. With normal local access, validation reached a one-card farm tooltip assertion that exposed a duplicated/incorrect separator. The tooltip was corrected and the full pass was recorded. An initial capture harness also produced no PNGs while waiting for the draw signal. Forcing the draw in the windowed harness recovered the captures. These were superseded attempts, with final checks listed above.

### While writing this report

The report independently checked the current source and tests for the guard conditions, geometry offsets and current rendering sequence. It checked the worktree and looked for the original report evidence files. The original logs, harnesses and PNGs listed below are temporary, and the original log and preview files checked at report time were absent. Historical test outcomes are supported by retained tool output, not a fresh run of the November workspace. A focused current-workspace test was also attempted. See the result below.

## 8. Current state and delivery

Local Godot implementation was the delivery for both November turns. There was no staging, commit, package export or deployment operation in those turns. At report time `main` has no commits, the index is empty, and no Git remote is listed. The source exists in the shared working tree as untracked files. There is no commit hash to use as a historical baseline.

Later entries in [STATUS](../STATUS.md) record public equipment, combat and web releases. For example, the fighter reference card release is recorded under `index.649c8106e29e9c0a.pck`, and the December 1 loading release is recorded under `index.fea28b14a93cf22e.pck`. The same status file preserves earlier point-in-time entries about individual changes awaiting redeploy. Those records are chronological project evidence, independent of this chat's local delivery. The report ran no live-origin checks and certifies no exact contents of the currently served package.

## 9. Known issues and remaining work

- No unresolved defect remained in the two scoped implementation turns after their final checks. The cave test proves vertical clearance against the map bound. The windowed review samples three camera views and three sizes and is not an exhaustive check of every camera angle, layout or display.
- The original seven-action fixture and exact bar heights describe the November layout. The equipment strip and current player-name UI can change those measurements. The original two-row combat equations are likewise historical evidence.
- Narrower or portrait interfaces, browser behavior for these exact November revisions, and the currently served build were outside the recorded checks. There is no version-control baseline to reconstruct that exact historical build.
- No new engineering task or release approval is implied by this report.

## 10. Engineer continuation guide

1. Begin with the [current GDD](../GDD.md), [architecture](../ARCHITECTURE.md) and [status](../STATUS.md). For cave or HUD geometry, start with `CaveView.rebuild()`, `_build_dungeon_masonry()`, and `DiceExpeditionScreen._build_panel()` / `_resize_board()`. For roll readability, start with `StageDie.settle()` and the encounter's `_queue_clash()`, `_begin_lift()` and `_queue_roll_modifiers()`.
2. Run `sh tools/validate.sh` from the project root with the pinned Godot binary. For a targeted screen check use `godot --headless --path . --script res://tests/test_dice_expedition_screen.gd`, substituting the local Godot executable if needed. The current validator also includes equipment, online combat and rendering suites.
3. Recommended visual regression, if touching these areas again. Open a local match, frame the board with Home, orbit near the deepest mine and deck-side walkway, and switch to top-down with O. Stage multiple actions at a farm and a shop; check that the deck and floor are visually separate, that the viewport meets the HUD, that slots stay inside the dock and that one click produces one command. Use 800×600 and two typical desktop sizes.
4. Recommended combat acceptance. Use a boss or monster exchange with a bonus or face-to-attack conversion. Both dice should show visible pips and highlight only their top faces once settled. The raw values should read clearly before the modified totals. Include a tie, a Shield-adjusted hit and Skip during a roll. Gauges should follow only the committed impact, and completing or skipping playback should leave the same authoritative result. If releasing a web build, verify the exact exported package and deployed behavior independently of these native checks.

## 11. Evidence index

| Reference | What it establishes |
| --- | --- |
| [Source scene](../../game/presentation/dice_expedition.tscn) and [board view](../../game/presentation/dice_expedition_view.gd) | Live Dice Expedition entry point, SubViewport, chamber and deck placement. |
| [Cave geometry](../../game/presentation/cave_view.gd), [screen](../../game/presentation/dice_expedition_screen.gd), [theme](../../game/presentation/dice_expedition_style.gd) | Floor and scene clearance, HUD layout, input and slot styling. |
| [Stage die](../../game/presentation/dice_expedition_stage_die.gd), [encounter](../../game/presentation/dice_expedition_encounter.gd) | Committed face orientation, highlight and combat timeline. |
| [Screen suite](../../tests/test_dice_expedition_screen.gd), [validator](../../tools/validate.sh) | Repeatable regression entry points. |
| [Project status](../STATUS.md) | Historical local verification and separately documented subsequent work and releases. |
| Original map evidence under `/tmp/` | `aoc-dock-validation-final.log`, `aoc-dock-review-final.log`, `aoc-dock-review.gd`, `aoc-dock-{overview,depth,top}-{800,1152,1920}.png`, and `aoc-dock-trade-combat-1152.png`. Representative log and PNG paths were absent at report time. |
| Original combat evidence under `/tmp/` | `aoc-top-face-validate.log`, `aoc-top-face-review.log`, `aoc-top-face-review.gd`, and `aoc-dice-{faces,totals}-{1152,1920}.png`. Representative log and PNG paths were absent at report time. |
