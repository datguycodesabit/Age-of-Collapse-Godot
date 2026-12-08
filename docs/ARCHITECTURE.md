# Technical architecture v0.1

Status: Phase 4 solo economy and proposed full match interfaces.

## Engine and boundaries

Godot 4.7.2 standard edition, typed GDScript. Start with the Compatibility renderer and simple original meshes. Use axial hex coordinates for rules and world-space positions only for presentation. Godot supports 3D and tightly integrated GDScript; this project's preference for them is an engineering judgment, not a claim that other engines cannot implement the design.

| Directory | Responsibility |
| --- | --- |
| game/simulation/ | Authoritative match state, commands, validation, rules, seeded random resolution |
| game/presentation/ | Main scene, 3D board, camera, UI, animations |
| game/ai/ | Chooses legal Dice Expedition commands and runs headless matched studies |
| game/data/ (future) | Versioned definitions for terrain, technologies, events and factions |
| assets/ | Editable art sources and imported assets |
| tests/ | Headless simulation and integration tests |
| tools/ | Reproducible local validation and asset tooling |

Only simulation owns gameplay facts. Presentation requests actions and displays copied snapshots/events. Player AI uses the same command path as humans. Neutral world-phase effects use simulation resolvers, never scene scripts. Rules can depend on Godot data types and RefCounted, but not a running scene tree or rendering.

## Sandbox map preview contract

`MapGenerator.generate(seed) -> MapData` produces the seed, generator version, ordered tile records, terrain counts, and surface bounds. Each tile retains its axial coordinates and stable ID. Version 7 favors compact growth and allocates two mountain ranges, two lakes, and three quarry sites. Mountain neighbors join at summit height to form continuous plateaus, and quarry neighbors share recessed floors. Matching terrain can also share elevations at three-tile corners. Borders between unlike terrains stay level, and the visible hex outlines follow the surface. Allocation, regional suitability, and decoration use separate seeded inputs.

A shared integer lattice supplies each tile's ordered surface triangles and four segments per edge. `MapData.height_at(world_xz)` interpolates those triangles and returns `NAN` outside the board. Presentation consumes the same faces for ground meshes and Jolt picking. Decorations and overlays follow the surface. Camera, hover, and selection belong to presentation.

The displayed seed and version identify a preview within the pinned engine. Versions 1 and 2 identified the earlier separated hex boards. Version 3 identified the continuous hills preview. Version 4 introduced flat tile bases and hexagonal mountains. Version 5 introduced lakes and quarry pits. Version 6 introduced lower mountain joins and connected quarry floors. The match snapshot, command, and save contracts apply to subsequent milestones.

The sandbox defaults to v11 square boards with independent width and length. Map data supplies positions, edges, and adjacency for square and hex layouts. Custom hex boards use a centered axial grid with the requested counts along each axis. The sandbox caps eager generation at 1,024 tiles. Hex presets use radii two through six. Depth maps use v11 with the same gateway rules in both geometries. V9 applies a shared world-space depth offset to tile surfaces and uses that axis to select scenery and shade ground colors. The first tile row is Surface. The Surface is a flat raised shelf. The renderer closes the height break with a rock face and uses the existing hop presentation when crossing it. The remaining rows are distributed across Entrance, Twilight, and Deep zones. The generator reserves a traversable route and records one bidirectional gateway edge at each zone boundary. Land adjacency rejects other crossings. Gateway terrain and models remain separate from the economy. The radius-six v7 layout remains available for compatibility tests. Generator v8 remains available as an opt-in prototype with cave regions, ravines, and crossing rules.

The camera chamber and cave terrain art are independent of the map generator. Ground colors and seeded scenery distinguish the existing terrain IDs while using the generated surface for prop placement. Its floor, walls, ceiling, stalactites, and stalagmites are seeded presentation meshes. The shell and formations fade along the camera’s sightlines and carry no picking bodies. The orbit camera clears the playable floor and shares zoom bounds across the wheel and keyboard.

## Dice Expedition

`DiceExpeditionMatch` owns the one-to-five-seat match independently of the
scene tree. `DiceExpeditionRules` and `DiceExpeditionBoard` encode the Python
viewer preset, ordered layout, deterministic routes and deck composition.
`submit({actor, revision, action})` accepts only a member of
`legal_actions(actor)` and returns the existing `CommandResult` with ordered
events. A rejected command preserves the full simulation and all random
streams. Tiles use row-major IDs on the 6×10 board. Public snapshots expose
positions, Energy, gear, banked totals, deck counts, collapse and final
standings. The active seat alone sees private hands and Pickaxe choices in
the local presentation, behind a turn handoff. The scene uses the existing
3D board and camera and issues the same validated commands as any other
caller.

`DiceExpeditionSettings` validates and copies setup values. The board
validates gate tiles and connectivity before a match or study starts.
Bots read public state, configured deck odds, their own hand, and available
sites and actions. The site forecast uses starting deck probabilities and
the public number of cards left in each zone. Only a legal Pickaxe action
exposes the cards a bot can choose between.
They submit through the same revisioned command interface as human seats.
Both adaptive policies score a bounded set of routes to available mining
sites and the Exit. Match settings select one to four turns of planning.
Forecasts spend estimated travel and mining Energy across refills, and
value the chance of holding or banking gold after a clear draw, a fight,
or a knockdown. Personality weights reflect patience, route preferences,
and willingness to carry gold. The forecast uses public occupancy and
configured probabilities. Future opponent actions and exact draws remain
unknown during the estimate. The policy replans from the next observation.
A seed derived from the saved match seed gives the policy one shuffled
lineup and selects one of four variants per style. Seat and command revision
make close calls reproducible without advancing any match RNG stream.
Restoring an older save replays its existing journal, then uses the current
policy for future automated turns. The save schema is unchanged.
The study runner uses bounded command batches to keep the setup window
responsive. Each pair uses the same board, lineup and seed with preset
and tuned rules. Presentation plays accepted movement, dice and collapse
events, then renders the authoritative snapshot. Turning animation off
snaps to that snapshot.

New local-match regular monster profiles copy the user's December 6
setup photos exactly, as transcribed in GDD and the reference test fixture.
The earlier additive attack/HP tuning is superseded. The boss stays at
center 8 and 28 HP. Enemy.LEGACY_PROFILES, historical boss center 4 and
HP 32 remain restore fallbacks before explicit saved settings merge,
so saved journals and deck orders do not inherit new defaults.
No save version or RNG contract changes. Print builders read the same
PROFILES, BOUNTY and boss settings. Normal rewards are carried gold,
while boss rewards are banked gold. The reference test also reproduces
every visible rounded two-Energy win percentage from the photos.

Opposed exchanges carry both committed rolls, the signed net damage,
Shield absorption, and each side's remaining HP or Energy. The arena
animates both dice simultaneously and applies only the indicated impact.
Bot and editor odds enumerate the same legal signed gaps. Ties leave
both pools untouched, and an opening Grenade still expires after a tie.
Godot save version 4 and Python journal version 6 persist the rule switch.
Earlier saves replay with their original combat resolver.

The main scene generates a layout for solo and pass-and-play quick starts.
Match Setup previews the same generator with an editable seed and also
supports a custom board. `DiceExpeditionBoard.generate(seed)` derives a
layout-only RNG from the match seed, samples distinct site tiles within
each zone, and validates the finished board through the existing
constructor. The journal stores resolved rows and gates. Restore uses
those rows and gates, so generator changes cannot change a saved board.
Matched studies resolve the board once for both sides.

Tile inspection shows location and site type. Movement markers and draw
availability come from legal actions. Board-side stack clicks and the
Draw button submit the same ordinary mining command. Shovel and Pickaxe
use their existing commands. The action bar groups buttons by action kind
and wraps them within the HUD. The 3D viewport ends at the top of the HUD.
The dungeon floor uses the lowest terrain bound as its vertical reference,
and side masonry and rock formations clear the board and deck footprints.
A separate ray-picking layer identifies the
stacks. A separate piece-picking layer gives prospectors and the boss their
own hitboxes. Piece signals and highlighted-tile clicks resolve through the
current legal-action list before submission. Thief’s Tools uses a cancellable
presentation selection with named target buttons and board markers; cancel
and invalid targets do not submit commands. The simulation accepts boss
challenges from its tile or any immediately surrounding square, including
diagonals across underground zone boundaries, while retaining Energy and
underground requirements. The deck props animate committed draw events and display only
public pile counts before a draw. Human draws flip beside their stack
and bot cards stay face down. Encounter playback
pauses the event sequence on every fight. Presentation dice follow an
authored path to the committed face and highlight it once it faces up.
The arena lifts each face number from its die into a large world-space label.
Player bonuses appear one at a time and merge into that label, updating its
running value. Monster profile lookup explicitly replaces the lifted face with
the committed attack value. Redacted online rolls use the generic difference
between die and total. All numeric labels and modifier tweens use the single
encounter timeline, so pause, automatic speed, and Skip affect them together.
The final comparison precedes the committed hit; ties have no impact. Side cards reuse
the original miniature art in isolated portrait viewports and host the live
Energy/HP meters. Their tables consume revealed Monster card faces or the
configured public enemy profile, and player outcomes use committed roll
bonuses. Unknown legacy/custom faces remain unknown rather than being
invented. Highlighting follows the raw settled die face; the arena retains
the resulting attack. This presentation metadata needs no server restart. Human-initiated
fights wait for Roll and Continue. Bot-initiated fights complete the
same sequence automatically. Duel events include gear contributions.
Only the active human seat sees its own private bonus names. Skipping
ends the animations and shows the same final snapshot and log as
natural completion.

The board camera opens near Surface and frames the stacks with the board
on Home. If a human draw starts offscreen or at overview zoom, the camera
briefly frames the stack and restores its previous view when playback
settles. Player camera input takes precedence over that restoration.
The cave fades scenery along camera sightlines to the board and stacks.
In-scene dialogs block gameplay and bot turns while the camera stays
available. Text fields retain editing input. The turn bar keeps round,
Energy and turn actions visible and moves secondary details into dialogs. The audio controller plays authored cues from
accepted events and persists preferences in a separate user config file.
The event feed keeps public results across handoffs and clears private draws.
The results screen uses the simulation's standings and winners.

`dice_expedition_monsters.gd` maps existing numbered zone/profile names to
nine cosmetic creature identities. Simulation cards, combat events, saved decks,
and network payloads retain their existing names and archetypes; presentation
converts copied events and labels only. Raw names still drive the exact configured
attack-table lookup, including hidden bot encounters. Unknown custom names retain
the generic model and original label. No save migration or protocol change is needed.

`dice_expedition_art.gd` is the editable source for the original procedural
meshes and materials, including the nine monster miniatures. Creature instances
share cached immutable geometry/materials and keep separate animated roots.
The view attaches site art and signs to tile roots so they move with collapsing
tiles. Pawn, boss, and rubble visibility follows
match snapshots and accepted events. Tile picking uses the terrain collision
meshes.

`dice_expedition_terrain.gd` builds beveled pavers, masonry courses,
quarry terraces, and exposed rock ledges. Grout follows the terrain
triangles where the board slope levels out. Stone layouts and colors vary
deterministically by tile. `HexBoard` accepts the expedition's tile and
boundary art at rebuild and keeps the shared tile-picking and collapse
logic. Tile seams define the grid, and legal move markers use a dark
border for contrast.

`dice_expedition_style.gd` supplies the scene-local theme and original pixel
icons. Private card art follows the same visibility rules as the associated
draw text and Pickaxe actions. The art uses editable Godot sources.

Version 2 saves record settings, human seat count, resolved layout, seed,
accepted command journal, remaining deck order, and next boss, combat and
theft RNG states. Version 1 restores the original five-human defaults.
Older saves with missing Treasure settings use the original deck values.
New matches and setup use the revised preset.
Restore validates a fresh replay and checks its final decks and RNG states
before replacing the live match. The scene writes data-only JSON via a
temporary sibling and rename. Godot uses its own seeded generator, with
independent streams for shuffling, card values, boss rolls and each seat's
combat and theft. Python seeds and saves belong to the Python lab.

Native version 3 saves add enemy profiles, duel settings, and independent
boss combat and duel RNG streams. Restoring version 1 or 2 keeps the
fixed-counter rules and the original boss movement. The match owns the
gate marker position, duel turn forfeitures, and boss victory eligibility.
The new `attack_player` and `attack_boss` commands use the same revision and
legal-action checks as mining. The UI builds combat feedback from exchanges
and uses the current snapshot for the marker. The shared odds calculator
consumes no RNG and supports bot choices and the setup preview.

## Solo expedition sandbox

The earlier `main.tscn` sandbox defaults to solo expedition mode on a seeded 6×10 layout with fixed crossings. Its underground surface is level, with a 0.42-unit Surface shelf, two stone cave mouths, and Prospector shops at deeper boundaries. Launch and Generate select a terrain seed. Cave terrain shuffles within zones around the fixed entrances, entrance approach, and boss corridor. Connectivity is checked before accepting a shuffle. Restart keeps the map and varies the character, discovery and reward decks, and dice using a separate deal seed. GameSession validates commands and owns Energy, explored sites, cards, boss progress, and extraction through ExpeditionState. The boss’s arrival and deadline determine the last intact row. Movement validation rejects destroyed tiles and the HUD renders the collapse from the snapshot. ExpeditionRules groups the Energy and card tuning. Public snapshots expose equipment and explored locations. The local player HUD gets only their treasure hand through a separate accessor. The private runtime snapshot includes the Discovery, Treasure, and Equipment deck order and both RNG states. Equipment rewards and shop purchases share one finite deck. The presentation draws the decks separately and animates only accepted discovery events. The dial animates snapshot changes and accepts no input. Shop commands validate location, stock, and treasure before taking a card or using the seeded RNG. Card faces are presentation data derived from the appropriate public or owner-only snapshot. Civilization mode remains available for the earlier rules and their regression fixtures.

## Phase 3 solo session

`GameSession.new(map)` reads the generated map and owns placement, the blue civilization, army location, ownership, and round state. `eligible_starts()` returns qualifying farmland and orchard IDs from the largest traversable component, with ties resolved by the smallest tile ID. `legal_destinations()` returns traversable neighbors when the active army has actions.

`submit(command)` accepts a dictionary with `kind`, `actor`, and expected `revision`. Founding and moving also require a tile ID. Validation precedes mutation. The revision increments once per accepted command and rejects duplicate submissions with the same revision. `snapshot()` returns portable state with a copy of ownership. Command results contain ordered events and the resulting revision.

The scene renders snapshots and animates movement events after commit. Input stays locked for gameplay while the hop runs, and camera input stays available. Canceling the animation snaps figures to the snapshot. Confirmed regeneration or restart creates a fresh session. Ending Round 15 completes the exploration run.

## Phase 4 solo economy

`EconomyRules` defines the prototype costs, starting reserves, settlement yield, army cap, and terrain-compatible producers. The session stores resources, population, army size, and one production record per tile. The settlement uses its own slot. `economy_reason(kind, tile)` drives both command validation and HUD explanations.

Founding grants 2 Food, 2 Materials, and 1 Knowledge before Round 1 production. Each round starts with one production event with totals and sorted building sources. Production is part of the accepted round transition. A building completed during a round enters the next payout. Round 15 completion pays no further income.

Snapshots copy balances and building records and provide next-round totals with settlement and building contributions. The presentation builds scenery from those records and samples the terrain for each footprint. Recruitment updates the existing army's figure count. Resetting a run creates a fresh session.

## Defensive Remnants

`GameSession.new(map, civilization_count)` can place neutral sites on the same land graph used for movement. The sandbox defaults to two civilizations for site allocation and exposes a count setting up to six. The solo player remains Blue. The snapshot includes each site’s kind, garrison and anchor, neutral ownership, and the seeded combat RNG state. The revision-checked `attack` command consumes one action, resolves dice and publishes the outcome. Captured sites retain their model and grant control without automatic income.

## Proposed data contract

GameState contains: schema version, ruleset version, seed and RNG state, round, phase, player order and active index, remaining actions, civilizations, tiles, unit stacks, neutral era, season schedule, deck order/discards, catastrophe, objective progress and outcome. Entity references use stable integer or string IDs. No Node references, camera transforms or file paths belong in saves.

Civilization data includes faction ID, population, three resource balances, era, purchased technology IDs and earned milestone IDs. Tile data includes axial q/r, terrain ID, controller ID, building ID, protection and depletion. Stacks include owner, location and unit count. Definitions are immutable during a match.

Proposed command interface, to be implemented in M1:

```text
GameSession.new_match(config, seed) -> snapshot
GameSession.submit(command) -> CommandResult
GameSession.snapshot() -> copied portable state
GameSession.serialize() -> versioned portable data
GameSession.restore(data) -> validation result

Command = {kind, actor_id, payload}
CommandResult = {accepted, reason_code, events, state_revision}
```

Validate active player and phase, action budget, IDs, ownership, geometry, capacity, prerequisites and costs before changing anything. Failure returns a stable reason and preserves the entire state, including RNG. Successful actions mutate atomically, consume the appropriate action, evaluate milestones/era gates, and emit ordered events. End Turn is a command that forfeits unused actions, not a third action. Round processing must be idempotent against duplicated UI input through revision checks or input locking; Phase 3 implements command revisions. Full-match round processing must preserve this guarantee.

Events describe completed facts such as unit_moved, resources_produced, combat_resolved and match_finished. Animation cancellation must not cancel or repeat a completed state transition. Battle events carry dice, modifiers, casualties, retreat and capture results.

## Determinism and saves

Use a dedicated RandomNumberGenerator; never global random calls. Iterate in stable order, shuffle decks once, persist their resulting order and RNG state. Guarantee deterministic replay within the pinned engine/ruleset; do not promise identical sequences across arbitrary engine upgrades.

Save a schema/ruleset version, full match state and next random state. Encode large RNG integers without JSON precision loss (for example decimal strings). Validate a save into temporary state before replacing the live match; reject unsupported versions, invalid ownership and out-of-range values. Write via a temporary file and atomic replacement where supported. A save/load continuation must produce identical events and final state to uninterrupted play.

## Validation

`sh tools/validate.sh` checks the pinned version, headless import and startup, deterministic map generation, and sandbox integration. Plain GDScript suites report an explicit result and return nonzero on assertion failure. CI must use the identical pinned engine and script when added.

Manual rendering checks remain necessary for selection, camera, colors, UI scaling, animation and performance. Record actual hardware and observed timings rather than inventing a frame-rate claim.

Official references: [Godot introduction](https://docs.godotengine.org/en/stable/getting_started/introduction/introduction_to_godot.html), [GDScript and other scripting options](https://docs.godotengine.org/en/stable/getting_started/step_by_step/scripting_languages.html). Stable documentation may advance; implementation must match the pinned installed release.

## Standalone localhost balance lab

`outputs/local_web_simulator/model.py` owns the separate Python balance rules.
It has no Tk, scene, browser, HTTP or wall-clock dependency. Energy determines
walking allowance; equipment purchases, repeatable farm activations and a
zone-collapse boss are state transitions recorded for replay. Invalid movement,
unaffordable farming and rejected purchases preserve state and RNG. Alternating
gateway edges determine adjacency and shortest return routes.

`engine.py` aggregates metrics and runs target searches. Each game gets one
seeded boss timeline shared by its players. Player encounter RNG streams are
separate from the boss RNG. Confidence estimates account approximately for
within-game correlation from shared boss rolls. `server.py` serves jobs on
loopback and the browser renders results; presentation does not mutate player
state. Automated experiments have no save/load contract for in-progress expeditions;
settings JSON uses version 2 and the UI migrates version 1's obsolete step cap.
The Python study pipeline and its settings files remain separate from the Godot match and its saves. Large Study stores completed match rotations in a
versioned SQLite checkpoint managed by the local Python runner. It resumes
between rotations using the original candidate settings and seed blocks.

`agent_match.py` adapts the same model primitives to manual player commands.
`AgentMatch` owns active seat, shared rounds, private encounter/potion streams,
resolved boss events, legal actions and final survivor standings. Commands include
actor and expected revision. Legal-action enumeration uses copies, preserving
live RNG; accepted actions alone append to the journal. Observations omit future
rolls, seed and opponents' private hands/logs. Extraction is an explicit command.
`agent_cli.py` supplies JSON create/observe/act operations, a stable sibling file
lock and atomic save replacement. Saves replay settings, layout and
accepted commands to reproduce RNG positions and round transitions. This is a
trusted local agent interface, not a security boundary. See
[agent protocol](../outputs/local_web_simulator/AGENT_PLAY.md).

The Zone 3 gate reward uses the existing per-player visited set and potion
inventory. The guaranteed pickup adds no random draw and is recorded in the
move event. Older journals omit the gate reward setting and restore with
the reward disabled and their saved monster attack.

Shared-deck mode owns one seeded deck per zone in each `AgentMatch`.
Monte Carlo jobs run complete matches in round order before aggregating
player results. The command journal regenerates deck order on restore and
replays consumption, item effects, targeting and upgrades. Observations
expose remaining counts, each player's own hand, and private Pickaxe choices.
Legal action queries preserve RNG and deck contents. Journals without
`shared_decks` continue to use the independent encounter resolver.

Dice mode records its ruleset flag in the journal. It regenerates private
card values and monster HP from a seeded stream, with separate per-seat
combat rolls. The original layout and accepted commands recreate cleared
rocks, movement, banked card inventory, and combat state on replay. Older
journals without the flag use their original encounter mode.

Version 4 adds opt-in duels and a moving boss to the Python Dice match.
`AgentMatch` tracks duel turn forfeiture and early boss victory. Seeded duel,
boss combat, and boss movement streams are independent. The moving boss
rolls only when a round actually resolves. Its current gate and advance
probability are derived from the public round, layout, and collapsed zones.
The match journal recreates results from the legal `AttackPlayer` and
`AttackBoss` commands. The scoring eligibility field `escaped` includes
the boss killer at early victory. Combat reports also track physical Surface
finishes separately.

Version 5 preserves the rolled encounter switch and editable enemy profiles
in the command journal. The original Monster card slot determines its
archetype, with no extra RNG draw during setup. The combat stream rolls a
counterattack only if the enemy survived the player's hit. Boss movement
still has its own stream. The probability model averages the same damage
faces and Shield values for the odds table and bot decisions. Journals
from versions 1–4 keep their fixed counters and saved gear rules.

Version-2 journals store the dice starting Energy and separate mine and farm
costs. Version-1 dice journals restore their round-one pool from the saved
refill and their farm price from the saved mine price.
Version-3 journals store the dice Monster and Treasure counts. Version-1
and version-2 dice journals restore with their original shared deck
composition and saved treasure ranges.
Dice journals also persist the shop currency setting. Journals without it
use card-count prices. Gold-value purchases deduct exact amounts from the
same carried and banked Treasure records that are used for scoring.
Dice journals without the full-Energy movement option retain adjacent
half-Energy movement. Full-Energy moves use a reachable destination
with a deterministic shortest path, recorded with the number of squares
traveled. The simulation resolves any pickups or deposits along that path.

The Strategy balance job runs independent command-driven matches on
matched seeds. Adaptive choices live in `adaptive_route.py`; the
simulation still validates and owns all game state. The study compares
fixed and adaptive lineups with one anchored shallow seat, pairs gear
experiments against no-buy opponents, and summarizes results by the
same baseline seats. Score and win intervals cluster results by game.

## Online multiplayer

`game/network/room.gd` owns room membership and wraps the existing match.
`server.gd` runs as a headless SceneTree on port 8790. JSON protocol version 1
supports create, join/resume, configure, start, action, release, and ping messages.
Connections are bound to seats by private random resume tokens. The server
supplies actor IDs and rejects stale revisions through the match API.
`online_match.gd` is a read-only presentation projection of server data.
Room state is in memory and expires after 30 minutes idle in the lobby,
60 minutes idle in play, or 15 minutes idle after completion.

The browser uses `/multiplayer` on its own origin. nginx upgrades this route
and proxies to the Compose multiplayer service. The private lab volume is not
mounted into the multiplayer service. See STATUS for deployment and acceptance evidence.

Host setup validates the full settings and resolved custom/generated board on
the server. The browser can review the public configuration. Each committed
update contains a revision, recipient-specific hand/actions/events, and the
accepted action for presentation pacing. Rejected commands preserve state and
randomness. Closing sockets are excluded from broadcasts. Automatic reconnect
uses the current connection's in-memory seat token and exponential retry delay.
Explicit rejoin after refresh reads the browser's most recently saved seat.
Multiple devices have independent seat storage. A second connection with a
valid token replaces its previous connection. Gameplay and map seeds are
independent, and only the resolved board crosses the network.

## Online entry and web startup presentation

`DiceExpeditionOnlineMenu` owns the Create/Join tabs and lobby controls and emits
presentation signals. The screen handles sockets and submits existing room
commands. Creating a room applies the chosen two-to-five player count through
the current configure command. Setup loads the authoritative settings and
resolved board instead of generating a new board when reopened.

The Web preset uses `game/presentation/web_shell.html`. Its visible-first HTML
overlay reports actual engine download progress, then preparing status. The
screen calls the shell's `aocGameReady` function through JavaScriptBridge after
the first menu frame is drawn. The engine boot image is disabled and its
background matches the shell. Failures display a Retry action. Docker gives
the game package, boot artwork and engine (including both audio worklets)
content-hashed names to avoid stale browser/CDN assets. Engine filenames retain
an `index.` prefix for the local Balance Lab's existing file allowlist.
`tools/package_web.py` hashes the complete engine file set independently from
the game package and generates deterministic gzip sidecars. Public nginx serves
compressed responses when accepted, keeps HTML revalidated, and gives only
hashed assets a one-year immutable cache policy. Missing files receive no
immutable policy. Security headers remain present in the asset location.

The menu does not create a throwaway match or build board geometry. Local
start/load actions draw a preparing message before construction and block
repeated input during that frame; loading failures retain their error message.
Combat nodes and portrait viewports are constructed once, at the first fight.
The gate PNG is an original raster expansion of the editable
gate pixel pattern in `dice_expedition_style.gd`.

## Equipment card strip

`DiceExpeditionEquipmentBar` renders permanent gear from the public player
snapshot and owned items/effects from the owner's private snapshot. Legal use
commands determine whether each card is enabled. The presentation component
emits item selections to the screen. The screen chooses among the existing
legal targets and submits the existing revisioned commands. It never consumes
an item or activates gear directly. Quantity and effect updates follow committed
snapshots. The strip uses one horizontally scrollable row and the existing HUD
resize callback keeps the board above it. A turn handoff hides private cards.
Online waiting uses only the connected seat's private view. Save formats,
command contracts, and multiplayer projections are unchanged.

## Online combat playback ownership

Incoming online match projections are queued by revision while participating
combat plays. Same-revision presence messages update connection flags without
replacing that encounter. Duplicate/older revisions are ignored. Newer updates
end stale public spectator playback. After a participating fight, public
snapshot runs coalesce to their latest state while retaining their received
log events; queued participating fights remain interactive. Missing revisions
snap to the full authoritative projection rather than animating incomplete
history. A notice explains pending live updates. Commands remain unavailable
until catch-up is complete.

The client locks input as soon as it submits an online action. Newer server
revisions acknowledge it, rejection restores legal input, and an unanswered
request enters reconnect after ten seconds. Buffered packets are processed
before an overdue request can trigger reconnect. JSON owner-only carried and
banked arrays are converted back to typed integer pools at the projection
boundary so HUD totals cannot abort a board refresh.

Encounter controls use the combat event's participants and the browser's seat.
A human participant gets Roll and Continue, including the defending seat in a
duel. Uninvolved viewers play the public encounter automatically. This
presentation path reveals the exchanges already resolved by the simulation and
consumes no additional resources or randomness. Host privileges affect lobby
management, and combat playback controls follow seat participation.


## Player names and room codes

Optional `player_names` metadata lives in match settings and native saves.
It is validated as up to five strings, each at most 20 visible characters,
trimmed on creation. Missing or blank names fall back to the seat label.
Names do not change simulation rules, seeded randomness or command identity.
Online rooms own each seat's chosen name and copy the lineup into match
settings at start. Host configuration cannot rename joined seats, and a
resume token retains the existing seat name rather than accepting a replacement.

The server generates five-character codes from a 32-symbol alphabet excluding
I, O, 0 and 1. Cryptographic bytes sample each symbol without modulo bias.
Generation retries collisions with live rooms and fails without replacing a
room if its bounded retry limit is reached. Codes are public room locators;
32-byte private resume tokens still identify seats. Join lookup accepts either
case and trims surrounding whitespace. Older-length codes remain accepted by
the entry field, while server restarts retain the existing in-memory lifecycle.


## Rendering budget

The project targets 60 rendered frames per second and uses 2× board MSAA.
Procedural miniatures batch repeated mesh/material pieces into MultiMeshes
within each model root, preserving root animation, materials and shadows.
Repeated static site models cache mesh/MultiMesh and material resources while
keeping independent live roots. Gateway and boundary geometry batches across
frames only within the same collapse row; lights remain attached to their
frames. Tiles, pawns and independently fading cave rocks are not merged across
visibility or animation boundaries.
Portraits render once per fighter change into fixed-size textures rather than
redrawing their models every frame. The encounter viewport freezes on manual
Roll/Continue prompts and resumes during animation; closed encounters disable
that viewport. The board viewport updates when visible. Performance evidence
reports draw-call counts separately from frame timing and the FPS cap.

Cave obstruction queries cache camera transform/projection, viewport, focus,
cave transform and sight-target changes. Fades continue until settled without
repeating obstruction tests or rewriting settled materials. Hover raycasts
refresh on pointer/camera/projection/viewport changes, board snapshots, rebuild
and input unblocking; clicks continue to cast their own immediate rays.
Simulation and online polling remain independent of these presentation caches.


## Web startup boundary

The HTML shell owns download/graphics/menu/ready/failed presentation, a slow-start
notice after 30 seconds without progress and an optional Retry after 120 seconds.
It starts engine/package loads concurrently with a worker WebGL probe; older
browsers use a released disposable canvas context. A probe timeout fails visibly
instead of repeating potentially blocking context creation on the main thread.
Startup is guarded against duplicate starts, and slow notices allow late success.
The scene signals `window.aocGameReady()` only after its menu frame is rendered;
engine start-promise completion alone does not hide the loading screen.
Engine exits, startup rejections and canvas context loss show recovery UI.
`window.aocStartup` exposes local phase timings for diagnosis, never match state.
The game keeps its unused board viewport hidden and ignores input/processing
while assembling the web menu across frames. These changes do not advance RNG,
submit commands, or change save/network contracts.

An opt-in custom Godot 4.7.2 web template and reproducible build instructions live
in `tools/web_engine/`. Its shader waits use native WebAssembly promises and one awaited native tick
per animation frame. Browsers lacking JSPI select the bundled official engine
before any engine load, sharing the same game pack and save paths. The official template remains the default unless browser acceptance
is explicitly recorded; native validation does not certify a web template.


### First local start and online join

Web match entry owns a preparation lock from receiving a new match through its
first drawn board frame. Board construction, setup population and presentation
refresh run on separate process frames. Local start/load and the first online
projection share this path. While the board is incomplete, input and bot actions
are blocked; socket packets remain buffered rather than opening another board
reentrantly. The next poll resumes normal revision handling after construction.
Native/headless entry retains its synchronous contract. No command, resource,
RNG, save format or room protocol changes are involved.

The shell records a separate local `aocStartup.match` readiness timeline. The
scene signals completion after the board frame, allowing browser checks to wait
for actual match entry. A slow transition gets the same bounded notice/optional
Retry and late-success behavior as initial loading. WASM traps after the menu
also restore the HTML recovery screen.

The opt-in engine honors existing `OS::yield()` registration checkpoints during
boot and yields between script parsing, analysis and compilation. Browser scene
callbacks use the native message queue in FIFO order, so input cannot reenter a
suspended renderer or deliver a release before a deferred press. Audio context
resume remains inside the browser input callback. This is a game-specific web
template, not an upstream general-purpose platform change.
