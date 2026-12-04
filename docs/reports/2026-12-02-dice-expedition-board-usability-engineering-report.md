# Dice Expedition board usability and generated maps — engineering handoff

**Report date** December 2, 2026  
**Source chat** Improve movement, cards, and maps  
**Implementation date** November 26, 2026

## 1. Executive overview

The user wanted to keep camera movement available when menus had focus, remove area risk previews, make mining and drawing cards easy to discover, reclaim board space from the large right sidebar, and introduce bounded map variety. The implemented Godot changes separated camera input from gameplay input, moved turn controls to a bottom bar, placed one clickable 3D card stack beside each underground zone, reduced tile inspection to location and site type, and generated site layouts from a fresh match seed.

The November 26 implementation passed the then-current Godot validator, and both desktop windowed checks completed. The source chat made no release or deployment. The December 2 workspace contains subsequent dashboard, online, combat, and performance work, some of which has separate release evidence. This report records the source chat and identifies relevant later changes so engineers can work against the current implementation.

## 2. Scope and source coverage

The source is the local Codex chat **Improve movement, cards, and maps** (ID `01a219e4-ea2c-7813-ae85-65a2819debf4`). The available record contains the November 26 request, planning and implementation turns, and the December 2 report request in America/Chicago time. The Codex history tool reported no older turn page. The review used its returned items alongside the available conversation, including the user's answers during planning, the approved plan, implementation results, screenshots shown in the transcript, and the final reply.

Some archived tool previews were truncated. The original temporary screenshots, review harness, and windowed log had disappeared by December 2, so the historical render checks could be reviewed from the recorded results but could not be reproduced from those files. The report cross-checks consequential claims against current code, tests, Git state, and project documentation. The workspace has no committed baseline, which limits attribution of individual lines after overlapping work.

The ported Dice Expedition simulation, fixed five-seat preset, deck and combat rules, bot policy, save journal, procedural board art, and earlier Controls dialog and Web release already existed. Later cave clearance and action-bar changes, online play, equipment UI, combat presentation refinements, and loading optimizations belong to other work. The [versioned GDD](../GDD.md) governs confirmed project requirements. This report records decisions from the chat without creating new requirements.

## 3. Requirements and constraints

| Category | Requirement or decision |
| --- | --- |
| Explicit request | Camera movement, especially WASD, should work with in-game menus open. The board should lose its area risk previews. Mining should clearly prompt a draw, with 3D cards drawn onto the board beside their stack. The turn sidebar should take less space. New games should randomize mines, farms, and shops within a distribution. |
| User-selected options | Place one stack beside each zone and reveal cards next to it. Use bounded site variation with fixed gates and Surface Exit. Limit hover to location and site type, and show the draw count and cost when the player can act. |
| Approved plan | Keep the 6×10 footprint, use the weighted site counts below, preserve a nearby farm, and retain an editable seeded preview and an explicit Custom map option. Keep turn handoff privacy, combat sequencing, the simulation command contract, and save compatibility. |
| Implementation choices | Use a bottom bar and Details dialog, process camera inputs over exposed board space, preserve text editing and menu scrolling, and briefly frame a distant draw before returning to the previous view if the player leaves the camera alone. |
| Project constraints | Godot 4.7.2 and typed GDScript. Simulation owns state, the map generator uses an independent seeded RNG, rejected actions preserve state and RNG, and presentation animates committed events. No application dependency or save schema was added for this work. |

The user selected the location-and-site-only hover treatment after inspection found remaining Treasure ranges. The dedicated risk, Exit, and boss-odds displays had already been removed in earlier work. The source chat addressed the remaining range text and kept exact odds available in the setup/balance tooling.

## 4. Work completed

### Camera and turn controls

- Replaced the HUD-focus restriction on panning and separated camera routing from the gameplay lock. WASD and arrows pan, Q/E rotate, O toggles overhead, Home frames the board and stacks, and the existing keyboard zoom works while the board is visible. Right-drag and wheel zoom work over the exposed board. Editing fields retain their keys, and a pointer over dialog content stays available to that content.
- In-game panels use a shared in-scene dialog for Controls, Audio, Setup, confirmation, Menu, and Details. Dialogs block board actions and bot decisions while the player can still move the camera. The dialog handles Tab focus within its content and Escape dismissal. The main menu hides the board.
- Replaced the full-height right turn sidebar and separate screen-space deck shelf with a bottom turn bar and a contextual action row. Round, active player, Energy, and turn or playback controls stay accessible. Details holds the hand, standings, and log. Menu groups Controls, Audio, Setup & Balance, Save, Load, and animation settings.
- Example of the hover change for the fixture farm at A3: `Zone 1 · A3 · Farm`, with draw count and Energy shown on the action when legal. The historical implementation had shown the area Treasure range on site hover.

### Mining and rendered cards

- Attached a 3D stack to a stone ledge alongside each underground zone. World labels show the zone and public pile count or closure. A legal ordinary draw highlights the current mining site and its corresponding stack, and the HUD offers a primary Draw button, such as `Draw 1 card · 2 Energy` when one card remains at a farm.
- Either activating the HUD action or clicking the lit stack submits the existing ordinary mine command. A spent site, shared farm limit, insufficient Energy, or empty deck can make the action unavailable. Shovel, Pickaxe choices, and rock clearing retain their existing distinct commands and targeting.
- The accepted draw animates a raised 3D card from that stack, flips the human player's card, and settles it on the ledge. A fight can pause the sequence before a second farm card. Bot cards stay face down and private draws clear at settlement or handoff, including on Skip. Card counts update as committed draws play. The camera can temporarily frame a distant reveal and hands control back on manual camera input.

### Board generation and setup

- Added `DiceExpeditionBoard.generate(seed_value)` for local solo and pass-and-play starts. The Surface Exit and shop and the three gate columns stay fixed. Generated underground sites occupy distinct eligible cells, excluding the gate tiles.
- Each zone rolls 2, 3, or 4 regular mines at 50%, 35%, or 15% probability, 1 or 2 farms at 75% or 25%, and exactly one underground shop. Zone 1 guarantees a farm within two walking steps of the Surface Exit. Zones 2 and 3 guarantee a farm within four steps of the zone entrance.
- Match Setup defaults to a fresh editable seed and a matching generated preview. Custom map mode retains tile and gate editing and access to the original fixed preset. A matched study uses the same resolved board on both sides. The generator extends local new-game entry points while fixed and custom layouts remain supported for fixtures, setup, and saves.

## 5. Architecture and interfaces

| Boundary | Implementation and contract |
| --- | --- |
| Layout and launch | [Board generator](../../game/simulation/dice_expedition_board.gd) hashes a namespaced seed into a dedicated RNG, samples eligible positions without replacement, and calls the existing constructor to validate symbols, gates, and connectivity. [Screen quick start](../../game/presentation/dice_expedition_screen.gd) and [Match Setup](../../game/presentation/dice_expedition_setup.gd) pass the resolved board into the match. Deck and gameplay RNG streams remain independent. |
| Input | The screen routes camera events to `DiceExpeditionView.handle_camera_input()`. The view reads continuous pan and rotate actions separately from one-shot commands and mouse gestures. `set_gameplay_blocked()` gates tile clicks separately. `DiceExpeditionDialog` owns overlay and focus behavior. |
| Selection and submission | The view tests terrain and stack targets using a physics ray. Named 3D layer 6, `Expedition Stack Picking`, identifies stack areas. The screen resolves the zone, checks that the human turn is open and the existing `mine` action is legal, then submits a revisioned command. The [match](../../game/simulation/dice_expedition_match.gd) remains authoritative through `legal_actions(actor)` and `submit({actor, revision, action})`. |
| Presentation | The match emits committed draw, combat, movement, and collapse events. The screen sequences them, the [3D deck](../../game/presentation/dice_expedition_deck.gd) displays permitted card faces, and the existing encounter UI runs combat playback. Clearing presentation or turning animation off settles the display to the committed match state. |
| Persistence | `serialize()` records resolved rows and gates, the accepted command journal, deck order, and RNG state in the existing format. `restore()` rebuilds the saved board, replays the journal, and verifies the resulting decks and RNG. The generator never redraws a board when loading old fixed, custom, or generated saves. |

Current source also routes online actions through its network path. That is subsequent work. The November 26 contract reviewed here is the local match path.

## 6. Decisions and alternatives

- The user chose a stack beside each zone over one stack on every mine or farm. This matches the existing shared zone decks. A highlighted mining site and the HUD Draw button keep the action discoverable even if the stack is outside a close camera view.
- The user chose bounded variation over fixed-count shuffles and randomized gate routes. Reserving the gates and a nearby farm preserved a predictable opening while allowing the site mix and placement to vary.
- Costs and counts appear at the point of action. Hover stays descriptive and leaves combat and reward odds to setup, balance, and bot logic.
- The UI uses the existing procedural stone and card art. The first windowed pass exposed an icon-only Draw button and small stack labels. The subsequent pass restored the visible button caption, clarified labels, and compressed the action and status into one row. The temporary camera framing decision is documented in [Architecture](../ARCHITECTURE.md).

## 7. Verification and evidence

| Historical check | Result recorded in the implementation turn |
| --- | --- |
| Full native validator | `sh tools/validate.sh` passed with Godot `4.7.2.stable.official.ed1daf0bf` after the final code changes. It covered import, startup, the earlier sandbox suites, Dice Expedition rules, screen behavior, setup, and bots. |
| Generated layouts | The rules suite checked 100 seeds from −50 through 49. All passed validation, reproduced their layouts by seed, retained fixed gates and the Surface shop, placed the required nearby farms, stayed within site-count bounds, and produced 100 distinct layouts. It observed every permitted mine/farm count combination in each zone. Separate checks compared the initial decks and RNG between fixed and generated boards with the same match seed and verified replay after save and restore. |
| Screen behavior | The integration suite exercised camera movement with HUD, Controls, setup text, handoff, and combat focus. It checked wheel zoom over exposed board space, projected stack clicking, working Draw buttons, empty or wrong-zone stacks, one-card farms, Shovel and Pickaxe, fight interruption, bot and handoff privacy, and parity for completed, skipped, and disabled animations. |
| Windowed Godot | Apple M5, Compatibility renderer. The review harness projected a stack position to a click, observed the accepted draw, and captured the board, seed preview, and face reveal at 1152×720 and 1920×1080. The original final bottom bar measured 96 px with Draw and 52 px during draw playback at both sizes. All six images passed image checks and the layouts and reveals were inspected directly. |
| Failed or retried checks | The first sandboxed validator failed at import because of macOS certificate-store and editor-settings access. A default-sandbox native window launch aborted. Running with the required local permissions resolved both. A projected-click test also needed to wait for the HUD and viewport layout after the action row changed. The optional contact-sheet tool lacked Pillow or ImageMagick, so captures were opened individually. |

**Report-time verification.** Read-only checks confirmed the current generator, camera and mining entry points, persistence behavior, test coverage, historical status entries, and checkout state. No validator, rendering, performance, or live Web check was rerun for this report. The exact original change set cannot be reconstructed from Git. Historical pixel measurements apply to the November 26 UI.

## 8. Current state and delivery

- **Local implementation.** The December 2 workspace still contains the core implementation and regression tests. Later changes include a wrapping, color-grouped action bar in place of the original horizontal contextual strip and updated cave clearance around the decks. There are also online and equipment input gates and preparation/loading logic. Follow the current scene and input code when making changes.
- **Version control.** The branch is `main` with no commits. `HEAD` does not resolve, the index reported no staged changes, and no Git remote was listed. There is no source-chat commit, tag, or PR to cite.
- **Deployment.** No export, package publication, or deployment was performed in this chat. [Status](../STATUS.md) separately records an earlier Controls/sidebar release and a December 1 public loading optimization release. That later release does not establish which exact artifact first shipped the November 26 changes, and the report did not compare deployed package contents to this workspace.
- **Documentation.** The implementation updated the GDD, Architecture, Status, and Decision D013. The December 2 turn adds this report only.

## 9. Known issues and remaining work

The source chat left no unresolved failure in the agreed local acceptance checks. The 100-seed check establishes structural bounds and repeatability. It does not establish multiplayer balance, site profitability, or fairness across the full seed space. The desktop snapshots do not establish the present layout at all window sizes. Mouse camera gestures are scoped to exposed board space and keyboard camera shortcuts yield to text editing. Those are intentional input boundaries.

The current online path and action-bar layout evolved after this implementation. Current end-to-end online interaction, current visual measurements, and the exact public package provenance remain outside the report's independent verification. No follow-up implementation or rollout has been approved in this chat.

## 10. Engineer continuation guide

The following are recommendations for future changes in this area.

1. Read the [GDD](../GDD.md), [Architecture](../ARCHITECTURE.md), [Status](../STATUS.md), and presentation and simulation `AGENTS.md` files. Confirm whether the requested follow-up affects the local or online match.
2. Reproduce camera and mining behavior in the [Dice Expedition scene](../../game/presentation/dice_expedition.tscn). Start a solo or pass-and-play match and follow the first farm within two steps of the Exit. Open a dialog and pan, orbit, and zoom. Confirm that board clicks cannot spend an action through the dialog. Verify that the Draw button and the lit 3D stack each submit one legal draw. Check card privacy and playback with Skip.
3. For layout changes, start at `DiceExpeditionBoard.generate()`, then review its consumers in quick start and Match Setup. Confirm identical-seed layouts, gate reservations, count bounds, opening routes, command legality, and replay for generated and authored saves. Recheck balance separately if changing site distributions or gate routes.
4. Run `sh tools/validate.sh` with the pinned engine. Review both desktop sizes and a narrower viewport after HUD or stack geometry changes. Use the latest Web export and release checklist if deployment is requested, and verify the deployed package hash and the actual click-and-draw flow.

## 11. Evidence index

| Evidence | Reference |
| --- | --- |
| User choices and implementation proof | Codex chat **Improve movement, cards, and maps**, local ID `01a219e4-ea2c-7813-ae85-65a2819debf4`, November 26, 2026 |
| Durable records | [GDD](../GDD.md), [Architecture](../ARCHITECTURE.md), [Decision D013](../DECISIONS.md#d013--seeded-site-layouts-and-board-side-draws), [Board-side cards and generated maps status](../STATUS.md#dice-expedition-board-side-cards-and-generated-maps), [Implementation Plan](../IMPLEMENTATION_PLAN.md) |
| Startup, input, and card code | [Scene](../../game/presentation/dice_expedition.tscn), [Screen](../../game/presentation/dice_expedition_screen.gd), [View](../../game/presentation/dice_expedition_view.gd), [Dialog](../../game/presentation/dice_expedition_dialog.gd), [Deck](../../game/presentation/dice_expedition_deck.gd), [Setup](../../game/presentation/dice_expedition_setup.gd), [Project input and physics layer](../../project.godot) |
| Simulation and tests | [Board](../../game/simulation/dice_expedition_board.gd), [Match](../../game/simulation/dice_expedition_match.gd), [Rules test](../../tests/test_dice_expedition.gd), [Screen test](../../tests/test_dice_expedition_screen.gd), [Setup and bots test](../../tests/test_dice_expedition_setup.gd), [Validator](../../tools/validate.sh) |
| Historical temporary evidence | `/tmp/aoc-board-review.gd`, `/tmp/aoc-windowed.log`, and `/tmp/aoc-{board,setup,draw}-{1152,1920}.png`. Unavailable at report time. Captures and logs remain represented in the implementation turn. |
