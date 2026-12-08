# Implementation plan

No calendar deadlines are committed. Each milestone ends with evidence, not an estimate of percentage complete. Numerical gameplay rules in GDD v0.1 remain prototype proposals.

| Milestone | Deliverable | Acceptance criteria |
| --- | --- | --- |
| M0 — Foundation | Engine pin, project, docs, instructions, local validation | Installed version recorded; project imports and starts headlessly; documents distinguish confirmed choices and proposals |
| M1 — Simulation | Hex grid, two players, commands, turns, production, save/load | Radius-two board has 19 unique tiles; adjacency correct; illegal/out-of-turn/blocked moves preserve full state; third action rejected; production exactly once; identical seed/commands replay identically; save continuation matches original |
| M2 — Interactive 3D | Hex meshes, camera, selection, placeholders, HUD | Select each tile accurately; orbit/pan/zoom; inspect terrain/owner; issue legal moves via commands; show rejected moves; two civilizations complete three rounds through UI |
| M3 — Civilization | Buildings, growth, eras, three research branches, shared faction bonuses | Costs enforced atomically; all three gates needed to advance; era unlock buys no technology; branch prerequisites enforced; all factions can access all branches |
| M4 — Conflict and neutral world | Dice combat, capture, retreats, neutral events, obstacles | Ties favor defenders; optional attack commitment spent correctly; blocked retreat resolves; neutral eras change exactly at 6/11; every card has tested no-target behavior; one event per round |
| M5 — Complete rules | Seasons, damage, catastrophe, objectives, scoring, basic opponent | Full 15-round match or valid early victory; reveal at start of 12; season mode correct; no repeat depletion; simultaneous survival and ties tested; AI submits only validated commands; 2/3/4-player setups have reachable objectives |
| M6 — Art and usability | Low-poly assets, animations, audio, onboarding, exports | Original/traceable assets import; actions legible at overview zoom; feedback matches simulation; new users complete tutorial; performance and timing measured on target hardware |

## Phase 1 — Generate and Explore a 3D Hex Map

Depends on M0. This solo sandbox brings forward map geometry from M1 and board inspection from M2.

1. **Board and camera.** Launch into a radius-six, shared-height 3D board with 127 pointy-top tiles and bounded orbit, pan and zoom. Q/E rotate, O toggles top-down, and Home frames all tiles in the current view.
2. **Seeded terrain and scenery.** Generate portable terrain records independently of the scene. The same seed and generator version reproduce the layout and procedural props. All six terrains are recognizable in windowed checks.
3. **Generator controls and inspection.** Regenerate from a valid seed without moving the camera, inspect any tile, and recover the overview with a separate action. Invalid seeds preserve the current board. Validate deterministic generation across 100 seeds, picking, HUD input and repeated replacement. Record graphical and performance evidence separately.

The terrain inventory is a **PROPOSED** preview distribution of 27 each for farmland, orchard, and mineral deposits, 20 research sites, and 13 each for ruins and mountains. Phase 1 acceptance covers map exploration. M1–M6 retain their full acceptance criteria.

## Phase 2 — Regional Generation and Continuous 3D Terrain

1. Build a continuous surface across the 127 existing territories with four segments per shared edge and soil skirts around the perimeter.
2. Generate bounded terrain allocations and a connected mountain range with version 3. The bounds and elevation profile are **PROPOSED** preview tuning.
3. Ground scenery, drape territory and inspection outlines, and use the same surface for height queries and Jolt picking. Preserve sandbox camera controls and seed regeneration.

The current version 7 **PROPOSED** preview uses 8–14 mountain tiles in two ranges, 6–10 lake tiles in two lakes, and eight quarry tiles in three sites. Within a range or quarry site, adjacent summits or quarry floors join at the same height across shared edges while territory outlines stay visible. Phase 2 validation is recorded in [Status](STATUS.md). Match milestone acceptance criteria remain in the table above.

## Phase 3 — First Civilization, Movement and Turns

1. Select an eligible start, found a settlement, and render the blue civilization with its two-unit army.
2. Commit adjacent movement through revisioned commands. Spend one action, claim territory, and animate the army from the accepted result.
3. Run two-action turns through Round 15 and confirm destructive resets during active exploration.

This is the solo preview. The match milestone criteria in the table above still apply.

## Phase 4 — Buildings and the Resource Economy

1. Credit one settlement and building payout at the start of every round and display the source breakdown.
2. Build one compatible producer per owned tile for 2 Materials and one action. Begin its income in the following round.
3. Grow population or recruit at the settlement using the shared action budget. The army caps at three units. These costs and yields are **PROPOSED** balance defaults.

The economic loop is verified in [Status](STATUS.md). Research and full-match milestones retain their own acceptance criteria.

## Deferred cavern regions and crossings

The sandbox currently uses the standard seeded hex board inside the camera chamber. The following map changes are deferred.

1. Generate three seeded regions across the 127-hex board with entrance-only starts. Separate them with two recessed ravines, each with a narrow bridge and a longer wall ledge.
2. Keep the existing movement and economy commands. Apply blocked-edge validation and guarantee that both crossing types lead to the depths. Deeper-region rewards and objectives are deferred.
3. Add a camera-aware cutaway and keyboard zoom. Validate seeded replay, route topology, blocked moves, tile picking, and readability at 1152×720 and 1920×1080.

## Follow-up: AOC-001 — deterministic hex simulation

Dependencies: M0, the sandbox map contract, and the Phase 3 solo session. Allowed paths: `game/simulation/`, `tests/`, `tools/validate.sh`, relevant docs. Implement axial coordinates, 19-tile preset, two civilization states, owned stacks and adjacent movement through the command contract. Use authored terrain fixtures for match tests. Preview terrain distribution carries no match-balance guarantee.

Acceptance: 19 unique hexes; six center neighbors; correct edge neighbor counts; adjacent friendly/unowned move succeeds; blocked, nonadjacent, off-map, hostile, wrong-owner, wrong-turn and exhausted-budget moves are rejected without any state/RNG mutation. Passing turn and ending the round produce exactly one payout and reset action budgets correctly. Tests run without a 3D scene.

Follow-up AOC-002: versioned save/load and deterministic continuation. AOC-003: connect the 3D board and HUD to match commands after interfaces stabilize. Avoid building all late-game systems before validating this interaction loop.

## Agent work and handoff

Each task records outcome, allowed paths, dependencies, interface constraints, tests and limitations. The repository issue template provides that structure. Use one agent until there is useful independent work. If parallel agents are requested, split simulation and presentation only after agreeing on the command/snapshot contract. Integration includes running the combined checks; individually successful branches do not prove compatibility.

Keep the root AGENTS.md short and task-independent. Nested files add local constraints; GDD and architecture contain detailed rules. Do not create many named agent personalities or copy the entire GDD into every instruction file. Codex supports repository guidance through AGENTS.md; see [official instructions](https://learn.chatgpt.com/docs/agent-configuration/agents-md).

Reusable skills can be introduced after a workflow repeats: Godot validation, gameplay feature implementation, asset import. They are not implemented here, and do not substitute for commands or tests. GitHub Issues track individual tasks if remote hosting is configured; no remote repository or issues are assumed to exist.

## CI and release setup follow-up

Add GitHub Actions once the target remote and runner platform are established: acquire the exact pinned Godot release, verify the downloaded artifact, run `sh tools/validate.sh`, then run the headless simulation suite. Do not report CI green until an actual run succeeds. Add export presets and smoke-test packaged builds before distribution.

## Private online multiplayer release

The approved release supports two to five human seats in live private rooms,
full host setup, recipient privacy, and browser seat rejoin. Acceptance includes
the pinned validator, full two-player and five-player matches through the public
WebSocket endpoint, browser custom-board/rule setup, private draw and refresh,
and solo launch while the online service is unavailable. Deployment evidence is
recorded in STATUS. In-memory rooms end when the multiplayer server restarts.


## Browser loading and computer usage — implemented, staged

Remove disposable startup geometry, defer combat construction, cache stationary
cave/hover work, reuse site resources, and batch boundaries by collapse row.
Version engine/worklet/package assets independently and serve gzip with safe
cache policies. Acceptance: pinned validator plus packaging regressions,
compressed/identity HTTP checks, normal-profile repeat-load caching, three-size
visual comparison, local Balance Lab asset compatibility and complete staged
two-/five-player matches. Results and limits are recorded in STATUS; this does
not mark a gameplay milestone complete or deploy the web image publicly.


## First-visit startup reliability — implemented and deployed publicly

Loader recovery, staged first local start/load and first online entry, rendered
match readiness, an opt-in JSPI template and isolated browser join checks are
implemented. Chrome fresh-profile 4× CPU entry checks passed the one-second task
budget; native validation and two-/five-player transport checks passed. Firefox
menu/first-board, absent-extension and compatibility-path results are recorded
in STATUS and outputs/startup_checkpoint_20261207/resumed.

The user authorized public deployment on December 7. Compose `game-web` selects
the tested custom template; standalone Docker builds retain the official default.
Deployment evidence and rollback are in outputs/startup_checkpoint_20261207/deployment.
The actual Wait dialog and affected physical devices have not been reproduced;
Safari and Windows/Linux browser checks remain open. The official fallback still
contains synchronous work above the custom task target. These checks do not mark
a gameplay milestone complete or constitute a public deployment.
