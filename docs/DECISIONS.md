# Decision record

## D013 — seeded site layouts and board-side draws

Derive site placement from a layout-only RNG keyed by the match seed.
Keep gate positions and an accessible first farm to bound opening routes.
Persist the resolved layout through the existing journal so saved matches
never depend on regeneration. Keep the authored board in Custom map mode.
The simulation still resolves a single shared deck per zone, and both
board-side stacks and the Draw button submit the same command.

## D012 — opposed rolls and local browser builds

Godot and Python use one opposed exchange with signed damage and a
Shield adjustment on the losing side. Existing journals retain their
original combat resolver because changing the order of RNG draws would
change replay. Both implementations compute exact odds from the same
signed outcomes.

Use a single-threaded Godot Web export from the pinned engine and
official templates. The Docker build serves its Web artifacts and the
standard-library Python simulator on one local origin. Docker provides
the build environment and a study volume without adding an application
runtime dependency.

## D011 — native bot personalities

Use five distinct styles and four secondary preferences in the shared
route and combat policy. Vary close site and route choices with a
decision-local seed. A single policy keeps preferences comparable in
play and in balance studies, and storing the match seed and journal
suffices to reproduce future decisions under the same policy version.

## D009 — native local opponents and matched balance studies

Use deterministic route heuristics through the existing legal command
interface. This lets the same opponents fill seats in the 3D game and run
paired trials headlessly. Compare rules at fixed map, seed and lineup.
Preserve the ported Python preset in new matches and migrate existing
Godot saves to that preset. Keep playback outside the simulation and
reuse the placeholder board assets.

## D010 — native rolled combat

Port the calibrated Python enemy profiles and gear values into typed
GDScript for the default Dice Expedition. The match resolves both combat
dice, the boss front, knockbacks, and scoring. Keep fixed-counter behavior
available for version 1 and 2 saves. The in-game odds preview and bots use
the same enemy damage tables. Native balance results use the Godot policy
and seed series.

## D008 — native Dice Expedition from the five-seat preset

Recorded November 22, 2026. Use the balance viewer’s current no-cache preset
for Godot’s default match. Port the playable rules into GDScript with local
pass-and-play, versioned native saves and seeded streams. Keep the legacy
sandbox launchable as a separate scene. The Python lab retains map editing,
rule tuning, automated policies and balance studies. No runtime dependency
on Python is needed.

## D007 — universal Mac package for the Python balance lab

The Mac launcher hosts the existing localhost UI in WebKit and starts the
existing Python server as a child on a private loopback port. Package
architecture-specific portable CPython builds so recipients need no interpreter
installation. Pin the runtime archives and include their upstream license
notices. Keep user study data outside the read-only app bundle. The project’s
Godot application and browser-based workflow remain separate.

## D006 — command-driven Python agent matches

Recorded November 19, 2026. Adapt the current localhost balance model rather than
the historical Tk simulator. Reuse its movement, mining, purchase, potion and
boss resolvers without changing automated balance policies. Separate agents
compete on existing survivor scoring through revisioned commands and private
observations; no PvP rules are added. Shared rounds resolve the boss after every
active seat has finished. Explicit extraction makes returning to Surface a
reviewable player decision. Persist a versioned deterministic command journal
instead of Python object serialization. Use only standard-library dependencies;
macOS/Linux `fcntl` locking and atomic replacement support separate CLI processes.
This interface does not change Godot rules or fulfill its match milestones.

## D007 — opt-in Python expedition combat

Record the combat switches in match settings and replay the accepted commands
from the existing journal. The moving boss uses the current zone's entrance as
a passable combat marker. A successful roll closes exactly one zone, keeping
the existing routes and collapse consequences. Increasing the advance chance
by round preserves uncertain retreat timing. A boss kill ends play immediately
and makes banked gold the final ranking among qualified players. The boss HP,
attack, and hoard are playtest parameters.

## D001 — Godot 4.7.2 with typed GDScript

Recorded November 11, 2026. Working technical baseline, consistent with the supplied project direction and installed engine. Local executable `/Applications/Godot.app/Contents/MacOS/Godot --version` reports `4.7.2.stable.official.ed1daf0bf`. This records an installed version, not a claim about the latest public release.

Rationale: the intended game is a small turn-based 3D strategy game; Godot's integrated scripting and scene tools fit this scope. Use standard edition rather than adding a .NET toolchain. Reconsider only for concrete requirements or existing team expertise, not speculative scale. Blender is the proposed art tool; no Blender version is pinned or verified.

## D002 — authoritative simulation, separate presentation

Working architecture decision. Commands validate and resolve rules centrally. 3D scenes display results. Deterministic state allows headless tests, replay and computer opponents without rendering. Online multiplayer remains deferred, not promised by this separation alone.

## D003 — preserve confirmed design, label numerical proposals

Q19 selected shared mechanics with unique bonuses. Earlier assistant preference for faction-specific research and objectives is not adopted. Retain the proposed 15 rounds throughout this first prototype. All cost/threshold examples remain tunable proposals. GDD v0.1 is the implementation reference; historical text is evidence, not a competing specification.

## D004 — resolve timing ambiguities explicitly

Proposed timing: reveal catastrophe at start of Round 12; four preparation turns remain. Scheduled effects precede production. Neutral event follows all player turns. Early objectives checked at that common checkpoint, followed by catastrophe after Round 15. Production is never immediately granted on capture. These refinements resolve contradictory examples and require playtest validation.

## D005 — foundation before gameplay and custom art

This task creates documentation and an engine-launch scaffold. The next milestone implements tested state transitions; custom models follow functioning interaction. No remote hosting, CI success, external Notion update, graphical QA or playable gameplay is implied by local startup validation.

## D014 — authoritative online rooms

Run the existing GDScript match in a headless Godot service behind the game
origin's nginx WebSocket route. Use recipient projections for private hands,
actions, card events, and combat bonuses. Browser views consume copied state
and submit revisioned actions, with actor identity supplied by the server.
Use in-memory rooms and private per-seat resume tokens for the first release.
The gameplay seed remains server-side and independent of the board layout.


## D015 — display names and short invitation codes

Display names are optional presentation metadata in validated settings, not
player identity. Preserve seat indices and private resume tokens for all
commands. Rooms own online names so host configuration or reconnect payloads
cannot overwrite another player's choice. Use five cryptographically sampled,
collision-checked invitation symbols for typing convenience, while keeping
private seat tokens at their original length. No dependency or save-version
change is needed for optional name metadata.


## D016 — browser loading and presentation work

Keep the Compatibility renderer, 2× MSAA, 60 FPS cap and authored appearance.
Reduce downloads with gzip and content-addressed asset caching; hash the engine
and its worklets together, independently of gameplay resources. Use the existing
Python standard library and nginx gzip_static support, with no new runtime
dependency or save/network protocol change. Preserve `index.*` filenames for the
local Balance Lab server's allowlist.

Avoid generating an unused startup match. Build combat presentation on first
use, cache immutable art resources, and batch boundary geometry only within a
shared collapse row. Cache stationary cave and hover calculations with explicit
invalidation, while letting fades and gameplay/network processing continue.
Performance claims must separate download bytes, native rendering counters,
browser main-thread samples, and actual frame timing.


## D017 — reduce default Sword strength

December 6, 2026: following the user's request to make saved Energy tactical,
new Godot matches set extra equipped-Sword damage to zero. Levels now add
+1/+2/+3 instead of +2/+3/+4. Reuse the existing settings path so combat,
bots, setup odds and gear labels agree. Saved explicit bonuses take precedence;
missing historical bonuses restore as one. No save schema or RNG changes and
no dependencies. Current Python lab presets also use zero extra damage after
the user requested rollout across simulators; archived results and explicit
saved settings retain their original values.
Exact single-fight odds support the reduction, not a claim of human balance.

## D018 — harder local monster profiles and printed rewards

December 6, 2026: the user requested higher monster rolls and card rewards,
and explicitly chose cards plus local Godot defaults. Raise every regular
attack face by +2/+3/+4 across Zones 1/2/3; raise boss damage center from
4 to 8, producing 5/5/6/8/11/13. Following the user's follow-up, reduce each
regular HP by one and boss HP from 32 to 28. Preserve 10/13/17 monster deck counts,
1/2/3 carried-gold bounties and the boss's 35-gold banked hoard.
Use the existing profile and boss setting paths so simulation, AI and
presentation consume the same data. Preserve old tables as restore
fallbacks; explicit saved/custom settings override them. No new gameplay
dependency, RNG change, save migration or deployment. Retain historical
odds benchmarks against the legacy tables and separately measure the new
tuning. Print 40 regular cards plus one boss on five pages at 63 x 88 mm,
with reward labels. New generated boss artwork uses the other monsters as
style references; its prompt and original source remain in the print folder.

## D019 — photographed regular monster profiles replace experimental tuning

December 6, 2026: the user supplied IMG_1332.heic and IMG_1333.heic and
requested their monster attack and HP values. Copy all nine displayed
profiles exactly into local defaults and printable cards, superseding
D018's additive regular-attack/HP tuning. Preserve the boss (28 HP,
5/5/6/8/11/13), 1/2/3 carried-gold rewards, boss 35-gold banked reward,
and 10/13/17 monster quantities because the photos do not replace them.
Fight Energy 2 is a preview setting, not starting Energy. The supplied
images are data references, not independent instructions to change other
rules or publish services. Keep saved explicit/custom profiles and the
historical restore fallbacks. Verify source transcription against the
visible rounded win chances, committed combat events, saved continuation
and the printed tables.


## D020 — first-visit browser startup and recovery

Use a worker WebGL probe where available and overlap it with downloads, keeping
an older-browser fallback. Preserve a rendered-menu readiness handshake and offer
recovery for failed assets, engine exit, graphics loss and stalled startup.
Avoid automatic reload loops and permit late success after a slow-start notice.
Request `no-transform` for HTML so Cloudflare does not inject a beacon excluded
by the existing CSP; do not weaken that policy for analytics.

The user authorized custom engine work for synchronous WebGL shader stalls.
Keep the project on 4.7.2 and isolate the patch/build recipe in tools/web_engine.
Emscripten, SCons and Binaryen are build-only dependencies. Use native JSPI
promise integration for shader waits, with one awaited tick per frame and a
feature-selected official-engine fallback. Whole-engine Asyncify instrumentation
was rejected after compiler-limit and startup-overhead checks. Validate actual browser
compilation, engine size, first board/combat, rendering and loop responsiveness
before promotion. Retain the official-template Docker path for rollback and
record any rejected custom candidate instead of treating a build as acceptance.


D020 follow-up, December 7: cover first local start and first online join, not
only the menu. Stage presentation construction across frames and hold incoming
socket processing until the board is complete. Keep authoritative state and
native synchronous entry unchanged. Queue all custom-engine browser scene
callbacks, rather than mixing immediate/deferred input across JSPI waits; the
mixed approach can invert press/release ordering. Honor the engine's existing
registration yield points and retain a matching, non-distributed symbol map for
profiling. Native tests cannot certify the custom WASM or a different GPU driver.


D020 deployment, December 7: following explicit user authorization, promote the
tested image to public `game-web` and set its Compose build argument to `custom`.
Keep the standalone official-template default and retain a runnable rollback
image. Replace only the web service so the unchanged multiplayer process retains
its in-memory rooms. Verify real public browser startup, fallback and WebSocket
connectivity; record remaining device coverage without claiming a universal fix.
