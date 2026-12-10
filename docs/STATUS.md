## Clearer opening menu — 2026-12-10

Shortened the introduction to one sentence and separated play choices from
Load match, Match setup, and Player names. Solo and pass-and-play now have
brief descriptions; Difficulty sits with solo play and displays plain names
while retaining lookahead IDs 1–4 and Standard's default of 2. All menu buttons
use the same minimum height. Results omit the mode descriptions to keep the
boss summary and standings on screen. Gameplay, saved data, and networking
contracts are unchanged. This change is local; it has not been published.

`sh tools/validate.sh` passed fully on Godot 4.7.2 after rerunning outside the
macOS sandbox (the initial sandboxed import could not access certificates or
save editor settings). A temporary windowed probe passed viewport bounds at
1280×720 and 1024×600, initial/resume focus, difficulty IDs, and boss-results
actions and bounds. Four rendered captures passed image checks and were
visually inspected. Save availability still uses the existing file-existence
check; no user save was created or overwritten for this UI review.
Evidence: [menu screenshots, probe and validation](../outputs/menu_clarity_20261210/README.md).

## Multiplayer defaults deployed — 2026-12-08

Rebuilt and replaced only the multiplayer server at the user's request.
New online rooms now use all nine photographed monster HP/attack profiles,
boss HP 28 and attack center 8, and the current reduced Sword bonuses.
The public game, both labs and tunnel retained their container IDs.
Restarting the server ended its prior in-memory rooms.

Added public-transport assertions for every default monster HP and attack
and the boss defaults. Isolated candidate and public WSS checks both passed
complete two-player and five-player matches, seat resume and atomic rejection.
`sh tools/validate.sh` passed fully. No gameplay implementation changed.
The older game embedded in the full lab was not rebuilt by this server update.
Image identities, rollback and logs: [server update](../outputs/server_update_20261208/README.md).

## Full Balance Lab published — 2026-12-08

At the user's request, published https://privatelab.dalioprojects.com/ through
the existing Age of Collapse Cloudflare tunnel to `http://age-of-collapse:8765`.
Cloudflare confirmed the route and automatic CNAME creation. Compose now sets
the full lab's allowed HTTPS origin and joins it to `public-edge` while retaining
its default network and existing `godot_ageofcollapse_studies` volume.
Recreated only `private-lab-1` using its existing image; game, multiplayer,
public lab and tunnel services were not recreated.

The HTTPS dashboard loaded and completed its initial 100-game, five-player
simulation, displayed results and enabled player CSV export. An internal
same-origin `/api/config` request using the new hostname returned HTTP 200.
The full lab has no login and its saved-study/search features are public.
This supersedes earlier descriptions of the full lab as network-isolated.
No gameplay code or numerical rules changed.

## Startup fixes deployed publicly — 2026-12-07

Following the user's deployment instruction, replaced only `game-web` with the
exact tested `aoc-startup:review-final` image (`sha256:20a6e3e3418ff289fa5404216375818a2ce881951d181002cfeeed791a7fcb16`).
The public Compose service now selects the custom template explicitly; standalone
Docker builds keep the official default and the bundled fallback remains active
for browsers without JSPI.

A fresh public-URL Chrome profile at 4× CPU throttling reached a playable five-seat
board without startup exceptions; its longest task through entry was 924 ms.
Another fresh public profile selected the official fallback, entered play and
received `pong` from the public multiplayer endpoint. Compressed engine/pack
bytes, sizes and caching passed origin checks. Both board captures were inspected.
Cloudflare rejected the non-browser Python probe with 1010, but actual Chrome
requests succeeded; no edge-security configuration was changed.

Multiplayer and both lab containers retain their prior IDs/images/start times,
preserving live rooms. A runnable rollback image is retained as
`aoc-game-web:before-startup-20261207`. See the
[deployment report](../outputs/startup_checkpoint_20261207/deployment/README.md)
for image identities, HTTP/browser evidence and rollback commands. Earlier staged
coverage and physical-device limitations remain documented below.

## First start and online join — implemented and staged, 2026-12-07

The user clarified that the problem occurs on first starting or joining a match
across operating systems. Web local start/load and first online entry now share
staged board/setup/presentation construction and a first-game-frame handshake.
Preparation blocks input and bot work and buffers incoming socket packets until
the board is complete. Native synchronous entry, state, RNG and command/save/
network contracts are preserved. Slow notices, optional Retry and late success
cover match entry; WASM traps after the menu also restore recovery UI.

The opt-in JSPI engine queues browser scene callbacks in FIFO order to prevent
renderer reentrancy and press/release inversion. It yields at the engine's existing
registration checkpoints, script-load phases and shader waits. An earlier
saved-match crash and a 1023 ms registration-budget failure were reproduced and
addressed; their evidence is retained rather than counted as successful checks.

Fresh-profile 4× CPU Chrome checks reached five-seat local play, saved-match
combat/roll and real two-seat online joins with longest tasks of 894–921 ms.
Exact final-source local/join checks measured 896/898 ms and local Retry passed.
Firefox cold/warm menus and a first five-seat board passed. Official fallback,
parallel-extension absence and default official-template local/join paths passed
functionally; the official paths still measured about 1.1 seconds of synchronous
work. Normal loading-time improvements and a universal Wait-popup fix are not
claimed. Safari, affected devices and Windows/Linux browser runs remain untested.

The final `sh tools/validate.sh` passed all checks, including staged-state/RNG
preservation, three packaging regressions and controller recovery. Isolated two-
and five-player transport tests passed resume, rejection and full completion.
No live service was restarted or deployed. The official template remains the
Docker default; the custom image is staged/opt-in. See the
[resumed startup report](../outputs/startup_checkpoint_20261207/resumed/README.md)
for reports, inspected captures, checksums, rejected probes and remaining coverage.

## Earlier startup pause — superseded, 2026-12-07

Stopped at the user's request. Loader/recovery, packaging and regression changes
are preserved. The custom Godot 4.7.2 JSPI engine is opt-in and **not release
ready**: normal Chrome startup tasks improved, but the slower-CPU sample still
blocked for 2.24 seconds and a one-seat saved-match browser fixture failed.
No public service was deployed or restarted. Temporary test services were stopped.
The official-template Docker path remains the default.

Earlier full native validation and two-/five-player transport matches passed.
Latest packaging/controller focused checks passed three Python tests and the
Node controller suite. Final `sh tools/validate.sh` completed all checks, including three packaging
tests and the startup controller suite; its log is saved in the checkpoint.
Native checks do not certify the custom web runtime.
Detailed findings, remaining acceptance, artifact manifest and the inspected
failure capture: [startup checkpoint](../outputs/startup_checkpoint_20261207/README.md).

## Boss card uses the regular monster format - 2026-12-06

Replaced the special dark boss layout with the regular cards' shared
renderer: light frame, colored header, portrait window, HP/bounty row and
six die/attack columns. Boss reads "Bounty: 35 Gold". Artwork source,
28 HP, six attack values and game rules are unchanged.
Rebuilt standalone boss PDFs/PNG and both five-page full-deck PDFs.
PDF verification checks boss bounty/attacks, all regular card values and
copies, page counts and sizes. Visually inspected the final standalone
card, Letter/A4 boss sheets and all ten full-deck pages.
sh tools/validate.sh and both packaging tests passed; git diff --check passed.

## Short bounty labels on printed cards - 2026-12-06

Changed the regular-card reward text to "Bounty: X Gold" as requested,
removing "WIN" and "CARRIED" from the printed labels. Rebuilt Letter/A4
full decks and one-of-each samples. Reopened PDF checks verified all 40
bounty labels per full set and no old wording; rendered and visually
inspected all ten full-deck pages. Stats, quantities and rules did not
change. sh tools/validate.sh passed, including both packaging tests;
git diff --check passed.

## Monster profiles copied from supplied setup photos - 2026-12-06

The user's IMG_1332.heic and IMG_1333.heic replace the earlier experimental
regular-monster HP and attack tuning. New local Godot defaults and all
printed regular cards now use the exact nine displayed profiles; GDD has
the full table. The independent transcription fixture is
tests/fixtures/monster_reference_20261206.json. The reference test checks
all nine HP values and 54 attacks and reproduces every fully visible
rounded win-chance percentage from the photos at two remaining Energy.
Cropped Zone 1 both-gear percentages were not inferred. Fight Energy 2
is only the preview setting; starting Energy and action costs did not change.

The photos do not replace boss stats, rewards or deck quantities.
Keep boss HP 28, faces 5/5/6/8/11/13 and banked reward 35; regular rewards
remain 1/2/3 carried gold, with 10/13/17 monster cards. Saved explicit
profiles and historical restore fallbacks remain intact. No live service,
Python lab setting or artwork changed.

Regenerated Letter/A4 full sets in output/pdf/monster_cards/, still 41
cards on five sheets at 63 x 88 mm with rewards, crop marks and scale guide.
Reopened print checks verify every copy, HP, reward and printed attack.
All ten final full-deck pages were rendered with Poppler and visually
reviewed, plus the one-of-each card preview.

sh tools/validate.sh passed fully, including reference stats, committed
combat/rewards, historical/current/custom saves, AI, UI, online playback
and both Python packaging tests. The first focused reference-test attempt
needed JSON numbers normalized to ints; the corrected focused run and
full validator passed. git diff --check passed.
Evidence: [reference transcription, odds and validation](../outputs/monster_reference_20261206/).

## Harder local monsters, lower HP and revised print set - 2026-12-06

Following the user's request and explicit cards-plus-local-Godot choice,
new local matches increase every regular attack face by +2/+3/+4 across
Zones 1/2/3 and reduce each regular HP by one. The boss now has 28 HP
and faces 5/5/6/8/11/13. Normal rewards remain 1/2/3 carried gold by zone;
the boss banks 35 gold and ends the match. Explicit saved/custom settings
retain their values. Missing historical settings restore the old profiles,
boss center 4 and boss HP 32; deck order, RNG and continuation are verified.
No deployed service, Python lab setting or in-game model was changed.

Both final full-deck PDFs in output/pdf/monster_cards/ contain 41 cards
on five pages: 10/13/17 regular monsters by zone plus one boss. All remain
63 x 88 mm with crop marks and a 50 mm scale guide. Every card labels its
reward; all printed HP and six attack values are sourced from game defaults.
Reopened PDF checks verify every copy, reward, printed table and paper size.
All ten full-deck pages were rendered with Poppler and visually inspected.
The boss's replacement print artwork follows the original cuboid miniature
style; its built-in image-generation prompt, references and untouched source
are preserved in output/pdf/boss_card/.

The exact Zone 3 Striker win chance with six remaining Energy, Sword 3
and Shield 3 falls from 99.92% to 47.59%, including the one-HP reduction.
With nine Energy, Sword 3, Shield 3 and Bow, the 28-HP boss's win chance
is 25.39%, versus 99.96% for the former 32-HP boss and old attack faces.
These are single-fight checks, not human or full-match balance evidence.

sh tools/validate.sh passed fully, including the new harder-monster/reward/
historical-save suite, bot risk checks and two Python packaging tests.
Earlier runs exposed an incorrect test mine location and two older tests
whose favorable boss outcomes depended on the old tuning; corrected the
mine fixture and pinned easy custom/legacy boss values for those UI and
personality fixtures. Separately verified Boss Hunter refuses the new boss
below its win threshold. Generated build/print/temp folders now have local
.gdignore markers so Godot skips the installer's /Applications symlink.
No gameplay milestone is marked complete.
Evidence: [validation and exact odds](../outputs/monster_difficulty_20261206/).

## Epic printable boss card - 2026-12-06

Added output/pdf/boss_card/ with a 63 x 88 mm final boss card, standalone
300 dpi PNG and PDF, and single-card Letter/A4 sheets with crop marks and
a 50 mm scale guide. Generated an epic basalt-guardian illustration with
the built-in image tool; preserved the untouched source and exact prompt.
The editable PDF builder reads default HP 32, hoard 35, arrival Round 12,
and six attack values 1/1/2/4/7/9 from the current game source.
Both final print sheets and the standalone card were rendered with Poppler
and visually inspected. Reopened PDF checks verify page sizes and counts,
title and primary stats; verification.json records source values.
No gameplay or in-game asset changed. sh tools/validate.sh was rerun and
failed at project import while scanning unrecognized resources in the
existing builds/balance-lab-macos-sword-20261206/disk/Applications tree.

## Full printable zone monster quantities - 2026-12-06

Expanded the print export to the actual default deck quantities: Zone 1
has 10 monsters (4/3/3 Balanced/Striker/Tank), Zone 2 has 13 (5/4/4), and
Zone 3 has 17 (6/6/5). Counts are read from DiceExpeditionSettings and use
the same repeating profile cycle as DiceExpeditionRules.deal().
The full Letter and A4 PDFs in output/pdf/monster_cards/ each contain
40 cards over five sheets (9/9/9/9/4), still at 63 x 88 mm.
Reopened both PDFs and verified every monster's copy count and paper size.
All ten final pages were rendered and visually reviewed in a contact sheet.
Gameplay is unchanged. The required validator was rerun and failed again
at project import while scanning the existing macOS disk/Applications tree;
full_decks_verification.json records the passing artifact-specific checks.

## Printable monster cards - 2026-12-06

Created Letter and A4 PDFs in output/pdf/monster_cards/, each with the
nine regular monster identities at 63 x 88 mm, cut marks and a 50 mm print
scale guide. Original game models were rendered to transparent PNGs using
Godot 4.7.2; HP and six attack outcomes come from the current default
DiceEnemyCombat.PROFILES. Custom match settings may differ.
Both final PDF pages were rendered with Poppler and visually inspected.
Programmatic checks verified one page, paper dimensions, all nine names,
and nonempty portraits without viewport-edge clipping. No gameplay changed.
sh tools/validate.sh was attempted: engine pin passed, project import hit
its 30-second timeout while scanning the existing
builds/balance-lab-macos-sword-20261206/disk/Applications tree and reported
unrecognized resources from that tree. This is not a passing full validator.

## Sword reduction deployed across games and simulators — 2026-12-06

Following the user's rollout request and explicit approval of the multiplayer
restart/room reset, rebuilt and recreated `game-web`, `multiplayer`, `lab-public`
and `age-of-collapse`. New Godot matches and all current Python five-seat,
fixed-counter, rolled and opposed preset endpoints now use Sword +1/+2/+3.
The separate `Age of Collapse Balance Lab` checkout's three presets and the
installed Mac app are updated too. The installed app has current simulator
sources and a verified ad-hoc signature. Reopen existing app/browser sessions
to load the update; saved explicit match settings retain their recorded values.
Archived study results, blind journals and historical installer images remain
historical evidence. Earlier nondice models have no comparable Sword attack
bonus and were not given a new combat system.

Public `https://play.dalioprojects.com/` and private `http://localhost:8765/play/`
serve verified package `index.0deae6afcc016744.pck` with matching full SHA-256.
Public and private labs each served all four reduced-bonus preset routes and
completed two-game simulations using them. Isolated staging and public network
acceptance passed complete two-/five-player matches, seat resume, rejected
commands, and the new-room zero-extra-Sword default assertion. All four live
services are running. The Cloudflare tunnel container is unchanged and the
private lab retains `godot_ageofcollapse_studies`.

The full Godot validator passed all 22 checks and two packaging tests. Python
suites passed 160 tests here and 148 in the separate lab checkout. The first
restricted Python HTTP attempt failed on localhost binding; the unrestricted
rerun passed. Staging origin-header configuration was corrected before its
successful checks. Automatic approval initially rejected the live restart;
the user explicitly approved the disruption before deployment proceeded.
Docker could not retain rollback tags/commits because old image layers had
been pruned; rollback would require rebuilding earlier sources.

The refreshed Mac installer is
`builds/balance-lab-macos-sword-20261206/Age-of-Collapse-Balance-Lab-macOS.dmg`.
It reuses the installed app's launcher and Python 3.13.12 runtimes, includes the
current validated simulator sources, passes deep/strict signature verification,
serves all four presets with zero extra Sword bonus, and completed a bundled
runtime simulation. Disk-image checksum verification passed. The original
packager's slow runtime download was stopped; this is a repack using existing
runtimes, not a successful download-based rebuild or a notarized release.
Evidence and logs: [rollout evidence](../outputs/sword_balance_20261206/).
No human-playtest or gameplay-milestone completion claim is made.

## Sword effectiveness reduced locally — 2026-12-06

Following the user's request to make saved Energy tactical, new Godot matches
use Sword attack bonuses +1/+2/+3 instead of +2/+3/+4. The existing setting
feeds authoritative monster/boss/duel combat, bot estimates, setup odds and
gear labels. Explicit saved bonuses retain their values; missing historical
bonuses fall back to +1 extra. Save version and random streams are unchanged.
Historical Python lab presets retain their original tuning.

Exact Sword-only Zone 3 Striker win probability at two remaining Energy falls
from 85.42% to 73.00%; reserving four Energy raises it to 86.30%. Across all
nine same-zone profiles, the reduction lowers two-Energy victory odds by more
than five percentage points, and saving two additional Energy raises the new
odds by more than eight points. Energy is measured after mining/entry costs;
these are single-fight probabilities with no Shield, Bow or Grenade. Shallow
combat remains easier; human and full-match shopping balance remain unverified.
[Exact odds](../outputs/sword_balance_20261206/exact_odds.json).

`sh tools/validate.sh` passed all 22 pinned Godot checks and both Python
packaging tests, including new authoritative Sword event checks for every
level, all-profile Energy sensitivity, historical/new settings replay and
continuation, and the missing historical setting fallback. The first restricted
attempt failed to write Godot editor settings; the full-access rerun passed.
[Validation log](../outputs/sword_balance_20261206/validation.log) and
[restricted attempt](../outputs/sword_balance_20261206/validation-restricted.log).
This is a local rules change; live deployment is pending. No milestone status
changed.

## Host availability restored — 2026-12-05

Following the outage report, public game and public lab returned HTTP 200.
Tunnel logs show all four QUIC connections timed out at 22:43:10 UTC
(16:43:10 America/Chicago) and reconnected at 22:43:25 UTC; the fourth
connection recovered again at 22:44:08 UTC after another remote close.
The underlying network interruption was not established. Neither the public
web container nor multiplayer had exited, and neither was restarted.
The public transport suite passed complete two-/five-player matches, resume
and rejected-command checks.

The private localhost host was stopped (exit 137, three days earlier).
Restarted its existing `private-lab-1` container without rebuilding or changing
the study volume. After startup, both `http://localhost:8765/` and `/play/`
returned HTTP 200. Public game, public lab and local lab each passed three
consecutive HTTP checks. Evidence: `/tmp/aoc-host-recovery-http.json` and
`/tmp/aoc-host-transport.log`. No gameplay or deployment image changed.

## Named monsters deployed to live Docker game — 2026-12-05

Following the user's deployment instruction, built and staged the nine-monster
presentation update and recreated only `game-web`. The public game at
https://play.dalioprojects.com/ now requests `index.83f9f7e88d52cdf1.pck`,
matching the verified staging package. The multiplayer server, public Balance
Lab and Cloudflare Tunnel retained their exact container IDs, images and
start timestamps, preserving existing rooms. The private lab was already
stopped and remained stopped.

The preceding full validator passed. Staging and public HTTP checks verified
package hashes, gzip/identity content equality, asset caching and revalidated
HTML. Complete two-player and five-player transport matches passed through
staging and the public endpoint, including resume and rejected commands.
Background browsers visibly confirmed named enemies in staged/public setup;
the live solo game also launched. Their captured warning/error logs were empty.
Removed the temporary staging container and retained rollback image
`aoc-game-web:before-monsters-20261205`. The deployed image is
`sha256:f8ac7428102b05699e0442590c8c842dcb3c3a8ca732c231a9c7adba8f755916`.
[Deployment evidence](../outputs/monster_presentation_20261205/README.md#live-docker-deployment)
includes build logs, HTTP/network results and before/after service identities.

## Named monster miniatures — 2026-12-05

Regular Dice Expedition enemies now display nine creature identities: Cave
Goblin, Fang Bat, Mossback Ogre, Ember Orc, Venom Wyvern, Crystal Golem,
Ashen Minotaur, Inferno Dragon, and Obsidian Colossus. Each uses original
procedural voxel art in combat and its portrait. Draw feedback, public logs,
and enemy setup share the same names. Internal numbered names and archetypes
remain intact, preserving saved decks, network events, customized profiles,
HP, die values, rewards, encounter odds, RNG state and command outcomes.
The boss and unknown custom enemy fallback are unchanged.

`sh tools/validate.sh` passed all 22 pinned Godot checks, including the new
monster presentation suite, and both Python packaging tests. Coverage includes
all nine mappings, custom HP/faces, hidden bot encounters, input-event and
snapshot immutability, save restoration and seeded continuation. A windowed
Compatibility run on Apple M5 passed and produced 36 encounter views plus two
setup views across 1152×720 and 1920×1080. Reviewed all four encounter contact
sheets and both setup captures; all 38 image samples passed checks without flags.
An initial restricted import failed to save editor settings, and a restricted
standalone run reported a macOS certificate error; successful full-access
reruns are recorded with those limitations in the
[evidence packet](../outputs/monster_presentation_20261205/README.md).
The initial implementation was local; the subsequent authorized deployment is
recorded above. No milestone status changed.

## Expanded study: one million simulated player outcomes — 2026-12-03

Completed 200,000 five-player games, 1,000,000 player outcomes and 36,391,412
accepted commands. The user revised the target from 500,000 games to one
million player outcomes while execution was underway. Retained 50,000 complete
games fitting the revised design; excluded other partial-run records. Final
design: eight configurations × two lineups × two seed blocks × 6,250 games.
The 12,500 distinct seeds are matched across comparisons and have zero overlap
with the earlier study's 300 seeds. Simulator sources, rules, fixed layouts and
fixed-depth policies are unchanged from that study; purchases remain disabled.

An independent streaming audit verified all 200,000 raw records, five unique
seats per game, source hashes, win accounting, route averages/rates, clustered
confidence intervals, seed-paired effects/intervals, final totals and seed
separation. All 16 batches passed. Eight reference reruns reproduced both route
records and full metrics exactly. Evidence, compressed per-game records,
manifest, CSV, summaries, updated Appendix Y and report-ready text are in
`outputs/engineering_testing_1000000_players_20261203/`.

Baseline route means were 26.69/15.15/8.90 gold with one shallow seat and
18.69/14.98/9.28 with rotating route counts. Shallow collection still leads.
Matched deep-score effects were −2.32 gold for a six-gold cache, −1.33 without
the entrance Tonic, and +1.24 with the original site layout. Across the study,
982,897 outcomes qualified on Surface; no deck emptied and no boss was
challenged. These results do not establish human behaviour, shopping balance,
generated-layout balance, or prepared boss-hunter performance.

All 157 simulator tests, 13 retained model tests, 22 pinned Godot checks and
two packaging tests passed in the recorded full-access runs. Initial restricted
attempts failed on local HTTP binding and Godot import access; both attempts
and successful reruns are retained. No gameplay defaults, deployments, GDD
requirements or milestone completion states changed. The original 4,800-game
report below remains a historical record; use the expanded results for the
larger sample.

## Engineering testing study and report — 2026-12-03

Prepared the three Testing & Evaluation rubric sections and a numerical appendix:
[report](reports/2026-12-03-testing-and-evaluation.md),
[appendix](reports/2026-12-03-testing-and-evaluation-appendix.md).
The controlled Python study completed 4,800 five-seat games (24,000 seat
outcomes, 873,162 commands) across eight configurations, two fixed-depth
lineups, and two seed blocks. Its 300 seed values were reused for matched
comparisons; this is not 4,800 independent seeds or a human playtest.
Resolved settings, source hashes, per-game records, CSV, and summaries are in
`outputs/engineering_testing_20261203/`.

The opposed control favored shallow farming in both lineups and seed blocks.
In the lone-shallow lineup, route mean qualified scores were 26.71/15.48/9.01.
The six-gold cache reduced deep score with these policies; a diagnostic traced
the interaction with their carried-gold mining-risk decision. Exact opposed
Zone 3 Striker odds at two Energy were 85.42% with Sword and 23.59% with Shield,
so historical sequential equipment calibration does not validate current odds.
No boss challenges occurred in this fixed-policy study. No gameplay defaults,
GDD requirements, deployments, or milestone completion states were changed.

Verified 4,800 distinct trial records and five seats per trial; eight selected
reruns reproduced route outcomes exactly. Two further reruns captured cache
diagnostics. All 157 Python simulator tests, 13 retained board-simulator tests,
and the pinned Godot validator passed, including its two packaging tests.
Restricted first attempts failed on localhost binding and macOS
certificate/editor-settings access; reruns with the necessary access passed.
Both failed and successful logs are retained. Historical chats and two commits
in the separate Balance Lab checkout were inspected; complete old releases
were not rerun. Recommendations remain further controlled balancing and human
playtests, with no claim of measured human match duration or enjoyment.

## Combat targeting update deployed — 2026-12-03

Following the user's deployment instruction, rebuilt and replaced only
`game-web` and `multiplayer` with the current validated workspace. The public
loader at https://play.dalioprojects.com/ requests
`index.465990a6f0cb497d.pck`, matching the isolated staging export. Thieves’
tools selection, direct miniature combat clicks, and expanded boss attack
angles are now available in the public client and authoritative server.
The multiplayer restart ended prior in-memory rooms.

The pinned full validator passed before deployment. Complete two-player and
five-player transport matches passed in staging and through the public
WebSocket endpoint, including resume and rejected commands. Public HTTP
checks verified the package hash, gzip delivery, immutable asset caching,
and revalidated HTML. A background browser loaded the public menu, started
solo, and opened the playable turn with highlighted destinations; its board
was visually inspected and its captured warning/error log was empty.
Python's default urllib client initially received an edge HTTP 403; curl,
the browser, and the Godot public transport checks succeeded.

Both Balance Labs and Cloudflare Tunnel retained their exact container IDs,
images and start timestamps. Temporary staging containers/network were
removed. Rollback tags were retained as
`aoc-game-web:before-targeting-20261203` and
`aoc-multiplayer:before-targeting-20261203`.

Deployed web image:
`sha256:ff881855ff32ce1aa4f74488b211e4e1b8a96e3af8d2b1261eb04a70710f31b3`.
Deployed multiplayer image:
`sha256:7942cd1ac32af2ece52eae5b219aa9bf2cb07879b44c9d020188bc182eaf7572`.

Evidence: `/tmp/aoc-targeting-release-validation.log`,
`/tmp/aoc-targeting-release-build.log`,
`/tmp/aoc-targeting-stage-transport.log`,
`/tmp/aoc-targeting-public-transport.log`,
`/tmp/aoc-targeting-public-http.json`, `/tmp/aoc-targeting-deploy.log`,
`/tmp/aoc-targeting-release-before.txt`, and
`/tmp/aoc-targeting-release-after.txt`.

## Combat clicks and thieves’ tools — local only, 2026-12-02

Added dedicated miniature hitboxes and direct player/boss click signals. Legal
duels and boss challenges can also be selected through their highlighted tiles.
Player duels retain cardinal adjacency, same underground zone, and Energy
requirements. Boss challenges now allow the boss tile and all eight surrounding
squares, including diagonals and the entrance side of an underground zone
boundary. Surface challenges remain unavailable. Costs and combat resolution
are unchanged; simulation still validates every command.

Thief’s Tools now waits for an explicit target on the board or a named target
button, with Cancel theft available. It steals exactly one random carried
Treasure from another living player in the same underground zone, consumes one
copy, and leaves banked gold alone. Invalid selections and cancellation preserve
state and RNG. Unavailable inventory cards explain the target requirements.
Teleport selection and the shared Surface Exit retain their existing behavior.

Verification: `sh tools/validate.sh` passed on Godot
`4.7.2.stable.official.ed1daf0bf`, including new boss-angle, rejected-command,
replay, miniature-raycast, theft/cancel, and JSON online-projection regressions.
The equipment suite also passed windowed with no script/engine error markers;
layout checks covered 800×600, 1280×720 and 1920×1080. The theft-selection
capture at 1920×1080 was visually inspected and passed image checks (no flags).
An initial sandboxed validator run could not access macOS Godot settings and
certificates; the final successful run used normal local application access.

Evidence: `/tmp/aoc-targeting-validation.log`,
`/tmp/aoc-targeting-windowed.log`, `/tmp/aoc-targeting.png`.
No export, deployment, live service request, or server restart was performed.
Online coverage used local recipient projections; live multiplayer/browser
acceptance remains for a separately authorized release. The expanded boss
range requires the updated authoritative server when eventually deployed.

## Loading optimizations deployed publicly — 2026-12-01

Deployed the validated `aoc-loading:staged` image by recreating only `game-web`.
The public loader at https://play.dalioprojects.com/ requests
`index.fea28b14a93cf22e.pck` and `index.engine.de495cbc9eb2ae94.wasm`.
Public HTTP checks confirmed gzip delivery for the package, engine JavaScript,
WASM and both audio worklets, plus immutable caching for the hashed URLs.
The engine download is 10,054,758 compressed bytes instead of 39,514,754 bytes.

Public two-player and five-player transport acceptance tests passed, including
seat resume, invalid-action rejection and complete matches. A fresh Chrome
profile loaded the optimized game and started a solo match; the board capture
was inspected. There were no game script/runtime errors. Cloudflare's injected
analytics beacon was blocked by the existing content-security policy; this
separate analytics warning is recorded in the browser evidence.

The multiplayer container ID and start timestamp were identical before and
after deployment, preserving its in-memory rooms. Private/public Balance Lab
services and Cloudflare Tunnel also kept their running containers. No server
restart was needed. Deployed web image:
`sha256:f734b2012eb72e0038056836d05d16ddeda9215698fedf6b0af04c7491176bc7`.

Evidence: `/tmp/aoc-loading-deploy-state.json`,
`/tmp/aoc-loading-public-check.json`, `/tmp/aoc-loading-public-transport.log`,
`/tmp/aoc-loading-public-browser.json`, and `/tmp/aoc-loading-public-board.png`.

## Faster browser loading and lower presentation work — staged 2026-12-01

Implemented without changing gameplay, renderer, 2× MSAA or the 60 FPS cap.
The main menu no longer constructs a disposable match/board. Local start/load
shows preparing status before geometry work; combat builds on first use.
Static site art shares cached resources, and boundary meshes batch by collapse
row with their original lights. Cave obstruction and hover picking skip repeated
stationary queries; camera/projection/viewport/board changes invalidate them,
and cave fades still finish. Simulation and online polling remain unchanged.

### Measurements

Native Godot 4.7.2 Compatibility on Apple M5, fixed seed 5 at 1280×720:

| Measurement | Before | After |
| --- | ---: | ---: |
| Menu construction (one sample) | 119.9 ms | 29.5 ms |
| Menu scene nodes | 2,015 | 758 |
| Board draw calls/frame | 949 | 690 |
| Waiting combat draw calls/frame at 1920×1080 | 1,009 | 750 |
| 1,000 stationary cave update calls | 244.7 ms | 0.42 ms |
| Board p95 frame interval | 16.68 ms | 18.08 ms |

These are workload measurements, not a demonstrated FPS increase. The measured
frame interval did not improve. First real match construction was 74.3 versus
83.6 ms in these samples; removing startup work does not make that first board
free. Board and combat comparison captures at 800×600, 1280×720 and 1920×1080
were inspected and passed nonuniform-image checks. Fixed-seed board differences
above six summed RGB levels affected less than 0.003% of pixels at each size.

Public nginx now serves deterministic gzip sidecars. Engine WASM transfers
10,054,758 bytes instead of 39,514,754 (about 75% less), engine JS 68,471 instead
of 279,815, and the game package 550,511 instead of 634,808. The engine and both
audio worklets share a content hash; the package has its own hash. HTML remains
revalidated; only hashed files receive a one-year immutable cache lifetime.
Normal persistent Chrome profiles reused engine/package/boot assets with zero
transfer on repeat visits. Incognito contexts did not reliably retain the large
WASM response, so their cache results are not used for normal-profile claims.

The final headless Chrome/Metal localhost sample reached the menu in 1,070 ms
before versus 783 ms after on a fresh profile, and 475 versus 592 ms on repeat
navigation. Repeat timing did not improve despite eliminating asset requests.
Three-second browser main-thread samples on a waiting board were 64% versus
21%; menu samples remained about 100% in this automated environment. These
are not whole-computer CPU/GPU, battery, total memory or cross-device guarantees.
The browser JS heap measurements fluctuated; no total-memory reduction is
claimed. Browser console errors were absent in the final run.

### Verification and staging

`sh tools/validate.sh` passed with no engine/script error markers, including
new stationary-work/resource/collapse checks and packaging regressions. The
packaging tests verify decompressed bytes, independent engine/package update
hashes, audio-worklet invalidation and rejection of an already-processed export.
HTTP checks passed for compressed and identity responses, cache/security headers,
missing assets and correct MIME types. The existing Balance Lab successfully
served the renamed engine/worklet/package files under `/play/`. Complete
staged two- and five-player matches passed, including resume and rejected actions.

Staged image: `aoc-loading:staged`, image ID
`sha256:f734b2012eb72e0038056836d05d16ddeda9215698fedf6b0af04c7491176bc7`.
Its package is `index.fea28b14a93cf22e.pck`. No public service was changed or
multiplayer restarted. Temporary staging services are removed after verification;
the image remains available for a separate web deployment.

Evidence: `/tmp/aoc-loading-validation.log`, `/tmp/aoc-loading-build.log`,
`/tmp/aoc-loading-native-before.log`, `/tmp/aoc-loading-native-after.log`,
`/tmp/aoc-loading-native-comparison.png`, `/tmp/aoc-loading-cards-comparison.png`,
`/tmp/aoc-loading-browser.json`, `/tmp/aoc-loading-headers.json`, and
`/tmp/aoc-loading-transport.log`. The exact web export is in
`/tmp/aoc-loading-web-export`.

## Complete update deployed — 2026-12-01

Following explicit user approval to deploy everything and restart multiplayer,
recreated game-web and multiplayer from the validated combined images. The
public browser loader requests `index.f8fa9706aaa37666.pck`, matching staging.
Both services are running. Public two-player and five-player transport suites
passed, covering five-character codes, named host/guests, case-insensitive join,
seat resume with retained names, rejected actions and complete matches with
consistent final state. The temporary staging services/network were removed.

The release includes player names, shorter room codes, the JSON hand-array
conversion fix, post-combat catch-up and stale spectator handling, immediate
online action locking, acknowledgment/rejection/timeout recovery, batched model
geometry, cached portraits, 2× MSAA and the 60 FPS cap. The full validator passed
before release; measured rendering and synchronization evidence follows below.
The approved multiplayer restart ended its prior in-memory rooms.

Deployed web image: `sha256:abd85c005eb75f078ba86a6dd01ea2d9a31401c25db00e845928084f897ea279`.
Deployed server image: `sha256:c6923da5ebe41cb56a6c7370b7fc787e4534353857b9b8992aebfc92a52888a8`.

## Rendering load and post-combat synchronization — staged 2026-12-01

### Rendering load

Native Compatibility measurements at 1280×720 on Apple M5 recorded 1,459 board
draw calls per frame and about 1,758 while combat waited for input. Procedural
miniatures now group repeated mesh/material pieces into MultiMeshes within
their original roots. Portraits render once per fighter instead of every frame;
the encounter viewport freezes at manual prompts and disables when closed.
The board uses 2× instead of 4× MSAA and the project caps rendering at 60 FPS.
The same probe recorded 949 board draw calls (35% fewer) and about 1,026 in
waiting combat (42% fewer). Menu calls stayed at 23. Native p95 frame intervals
changed from roughly 11 ms uncapped to 16.9 ms under the intentional 60 FPS
cap; those intervals are not evidence of a browser CPU speedup. Results are in
`/tmp/aoc-render-comparison.json`. The batched art and cached portraits were
inspected in captures at 800×600, 1280×720 and 1920×1080; all passed image checks.

### Online synchronization

The live design let every client replay old turns behind combat. Catch-up now
coalesces old public snapshots to the newest board, retains their received log
events, stops stale spectator playback, and preserves the viewer's queued or
open participating fights. A notice and Skip to live explain a manual fight
that trails the server. Missing revision history snaps to an authoritative
snapshot instead of animating from the wrong starting positions.

A real JSON/WebSocket regression also reproduced a HUD error: JSON erases
GDScript array element types, and the carried Treasure array could not enter
the typed gold-total helper. Owner-only carried/banked pools are now rebuilt
as integer arrays at the projection boundary. Tests round-trip projections
through JSON rather than relying on native typed dictionaries.

Online actions now lock input until acknowledged, reject repeat clicks,
recover input on rejection, and reconnect after an unanswered ten-second
request. Buffered acknowledgments are processed before a long browser frame
can trigger that timeout. Gameplay rules and RNG remain unchanged.

### Combined verification and release

The final `sh tools/validate.sh` passed on Godot 4.7.2. Added regressions cover
spectator catch-up, six turns queued behind a manual fight, preserving a queued
participating encounter, missing revisions, real local WebSocket double-click
and rejection handling, buffered acknowledgments, JSON Treasure totals and
request timeouts. Complete two- and five-player matches passed through an
isolated staged nginx/server, including player names, short codes and resume.
Both images contain the combined fixes plus the previously staged name and
five-character-code features. The staged package is `index.f8fa9706aaa37666.pck`.
A browser host named Ada created the five-character room KAEYL, a native
guest named Bo joined, and the browser moved, drew an Energy Potion and
advanced through the guest turn to Round 2. Nameplates, Energy and inventory
updated correctly; the browser console reported no errors. Live deployment still awaits explicit permission
for the server restart that ends current rooms; no live service was changed.

## Player names and shorter room codes — staged 2026-12-01

### Player names

Player names are available in a new main-menu dialog, Custom setup, and the
online Create/Join entry. Up to 20 visible characters are accepted; blank
entries use Player/Bot defaults. Names appear in board nameplates, turn/status
prompts, targeting, logs, combat cards, standings and results. Native saves
retain names in optional settings metadata. Rooms own online names, preserve
them on seat resume, and keep host configuration from replacing them.

### Shorter room codes

New rooms use five cryptographically sampled symbols from an alphabet that
omits I, O, 0 and 1. Codes are case-insensitive and trim surrounding whitespace.
Collisions retry without replacing an existing room; bounded exhaustion fails
room creation. Private 32-byte resume tokens and seat authorization are unchanged.

### Verification and deployment

`sh tools/validate.sh` passed on Godot 4.7.2 with zero engine/script error
markers. Added checks cover invalid/Unicode/blank names, save replay and
unchanged RNG/decks, setup and quick-start naming, nameplates, lobby display,
1,000 distinct short codes, forced collision retry and exhaustion, online seat
name ownership and reconnect. Complete two- and five-player matches passed
against the new isolated staging server through nginx, including names,
normalized five-character codes, resume, rejected actions and consistent state.
A staged browser entered Ada, created a room and displayed Ada beside the
five-character code PY5Q9. Native captures inspected setup and online entry.

Both matching Docker images are built. The live deployment was rejected by
automatic approval review because recreating multiplayer ends every in-memory
room and needs specific user approval. No live services were changed. Deploy
web and multiplayer together after approval, then rerun the public transport
suite. The staging containers/network remain available for review.

## Fighter reference cards beside combat — 2026-12-01

The encounter has a player card on the left and a monster (or duel rival) card
on the right. Each reuses original miniature art in a portrait viewport and
shows its live Energy/HP, a resource bar, and a six-row die-to-attack table.
Settled dice highlight the matching rows. Player tables include current Sword,
Bow and opening Grenade contributions and refresh for each exchange. Opponent
private item names stay generic online. Existing lifted totals and modifiers
remain between the cards; damage updates the losing side's card.

The tables use revealed card faces or configured public enemy profiles, so
custom enemy tuning is respected. Unrecognized legacy/custom faces stay
unknown rather than displaying guessed attacks. This needs no simulation,
command, save or server change. Portrait art and styling remain editable Godot
sources with no new asset or runtime dependencies.

`sh tools/validate.sh` passed on pinned Godot 4.7.2. The new checks cover
portrait construction, all six attacks, rolled-row highlighting, losing-card
resource updates, Grenade expiry in later exchanges, live custom Monster
faces, viewport containment, and private online duel bonuses. Spectator tests
normalize timeline speed while inspecting a specific committed exchange.

The deployed package is `index.649c8106e29e9c0a.pck`, confirmed in the public
loader. Two-player and five-player complete-match network acceptance checks
passed through staging and the public endpoint. Only game-web was recreated;
the multiplayer service and existing rooms remained running. The staged
browser loaded, drew cards and returned to the board without console errors.

Three windowed captures at 800×600, 1280×720 and 1920×1080 were inspected and
passed image checks, including small-window margins and the highlighted
player and enemy outcomes. Captures are `/tmp/aoc-cards-WIDTHxHEIGHT.png`.

## Dice numbers lift and absorb modifiers — 2026-12-01

Combat now lifts both rolled face numbers directly from their dice into two
large attack values. Each Sword, Bow and Grenade bonus appears below its
number, floats into it, then updates that same running total. The enemy's
face-to-attack lookup uses a separate label (`Face N = M attack`) and replaces
its value during the merge. Private online equipment stays represented by a
generic bonus. The arena labels the human viewer's value as Your attack.
The old bottom equations are absent in opposed combat. Final comparison,
Shield reduction, and impacts still consume the committed exchange.

All lift, modifier and total animations share the encounter Tween and clear
on Skip/close. No simulation, save, networking or RNG behavior changed.
The full pinned `sh tools/validate.sh` passed. Regressions check rising raw
values before bonuses, sequential 2→4→5→9 totals for Sword/Bow/Grenade, explicit
monster conversion, unchanged gauges until comparison, ties and monster wins,
cleanup on close, redacted guest/spectator bonuses and unchanged match state.

Seven windowed captures passed image checks and were inspected individually:
lift, Sword, merged Sword, Bow and final totals at 1280×720, with the final
comparison also at 800×600 and 1920×1080. Native preview captures are in
`/tmp/aoc-lift-*.png`. A staged browser drew a real monster, rolled it, and
showed the new floating attack values with no browser console errors.
The web image is deployed as `index.5b3d410ac74b790f.pck`, verified in the
public loader. Complete two-player and five-player network matches, resume
and rejection checks passed through staging and the deployed public endpoint.
Only game-web was recreated, preserving the running server.

## Live combat cleanup and movement choices — 2026-12-01

Published the combat presentation cleanup and clearer movement guidance to
https://play.dalioprojects.com/. The loader now requests
`index.344143837a1a8042.pck`. Only `game-web` was recreated; the multiplayer
server kept its running process and existing in-memory rooms.

The existing simulation already offered a choice of one-space or two-space
moves for 1 Energy. The turn hint now states that choice, the Controls dialog
explains it, and hovering a legal destination shows its 1-Energy cost. The
hint follows configured movement range, Boots and the owner's Speed Potion
effect. No movement rule, save schema, or server command changed.

The full pinned `sh tools/validate.sh` passed. Additional regressions verify
both destinations with exactly one Energy remaining, identical cost for either
distance, atomic rejection when exhausted, and the UI's destination costs.
The first validation caught a private-effect lookup in the hint; it was fixed
to read the owner-only snapshot before the successful validation and final
image build.

The staged browser moved one square (Energy 4→3), then two squares (3→2).
Staging and the deployed public WebSocket endpoint each passed complete
two-player and five-player matches, seat resume and invalid-action rejection.
The public browser confirmed the new content-hashed package in its loader,
loaded a new solo match, and displayed the one-to-two-space movement hint
and both destination ranges. Its browser console reported no errors.

## Clearer combat comparisons — 2026-12-01

Combat playback now replaces the settled face labels with one attack line per
fighter. Monster dice explicitly map to attack values, and player bonuses stay
in a single equation. A named winner and compared totals appear before the
hit. The losing line dims; ties highlight both lines and produce no impact.
Damage and any Shield reduction share one outcome line. Simulation rules,
seeded results, and save/network formats are unchanged.

Online projections previously redacted equipment fields and then the arena
mistook that player roll for a monster conversion. Redacted player rolls now
show the generic bonus needed to reach the committed total without exposing
private equipment names.

`sh tools/validate.sh` passed on Godot 4.7.2 after the cleanup. Presentation
regressions cover a player win despite the monster's higher face, a monster
win with Shield reduction, ties, winner announcement before gauge changes,
one line per fighter, defending guests and spectators with redacted bonuses,
and playback preserving committed state. The online regression failed under
the previous roll classification and passed after the fix.

Five windowed captures were inspected: player win, monster win and tie at
1280×720, plus monster wins at 800×600 and 1920×1080. Each image passed the
image checks and the labels remained inside the encounter panel. The contact
sheet helper was unavailable because Pillow/ImageMagick were absent; captures
were opened individually. The sandbox-only validator first failed on Godot's
certificate/settings access; the full validator passed with that local access.
These are local source changes; the public web build has not been redeployed.

## Guest Roll controls and online playback — 2026-12-01

Online combat controls now follow the event's participating seats. Guests get
manual Roll and Continue for their own encounters, including defense in a duel.
Uninvolved viewers watch automatic public playback. Incoming authoritative
updates queue by revision while an encounter is open. Same-revision presence
updates retain the paused encounter, and duplicates/older revisions are ignored.
After Continue, playback applies queued updates in order before enabling new
commands. Initial match entry closes its lobby.

The previous receive path canceled any ongoing playback on each new match
projection. That allowed another player's next turn or a presence broadcast to
interrupt a guest's Roll prompt. The new queue preserves the participant's
controls and uses the combat event to select manual playback independently of
the next authoritative actor.

The full pinned Godot validator passed with a new online-combat suite covering
manual host and guest encounters, a guest knockout that advances the server's
turn, repeated presence updates, queued/duplicate following turns, Roll and
Continue without extra RNG/resource spending, ordered catch-up, stale snapshots,
defending guests, spectator automation, and lobby dismissal at match start.

A real staged browser joined as Player 2 while a separate native test host ended
its turns immediately. Player 2 drew a monster, retained the Roll prompt after
the host had already advanced its following turn, manually rolled, and waited
at Continue. Continuing returned to Round 2 with Player 2 at the Exit with two
Energy. The browser console reported no errors. The final web package is
`index.292c2f458a708417.pck`. The public browser loaded the deployed build
successfully, and complete two-player and five-player network checks passed
through the public endpoint. Only the web service was updated for this release.

## Equipment cards in the bottle bar — 2026-12-01

The equipment strip retains owned cards in one horizontally scrollable row.
Drawn consumables show their quantity and remain until used. Bought Boots,
Sword and Shield appear as equipped immediately, with upgrade levels where
applicable. Bow, Coupon and Energy Canister show passive benefits, and Speed
Potion and armed Grenade remain represented while their effects are active.
Unavailable cards stay visible with requirement tooltips. Targeted cards use
one player selector and the existing Teleport destination markers. Item-use
buttons were moved out of the general action list to avoid duplicate controls.

The strip reads public gear, the owner's private hand, and existing legal
commands. Pass-and-play handoffs hide private cards. Online players can see
their own inventory while waiting, with use disabled. Simulation rules, save
schemas, and network commands retain their existing contracts.

`sh tools/validate.sh` passed, including the new equipment-bar regression suite.
It covers duplicate quantities, item use and removal, unavailable-use atomicity,
passive/active effects, real draws, target selection, Boots purchases, save
restoration and movement reach, local handoff privacy, online private snapshots,
and dock bounds at 800×600, 1280×720 and 1920×1080. Full two-player and
five-player network matches passed in staging and through the public endpoint.

The staged browser playtest used seed 5 with the authored board. The player drew
an Energy Potion and four gold at the farm, banked at the Exit, and bought
Boots. The bar showed Boots as Equipped beside the stored potion. The same
scenario passed in the public HTTPS browser. Selecting the stored potion
restored Energy from zero to three, removed its card, and left Boots equipped.
The browser console reported no errors. The deployed package is
`index.efb992c5f9285a5d.pck`.

Docker Desktop was stopped when work resumed. Starting it restored the tunnel
and multiplayer service. The existing lab containers were restarted, and the
new web image was deployed to `game-web`.

## Online menu and branded web startup — 2026-11-30

The public Web build now has separate Create and Join tabs, a fixed two-to-five
player selector, conditional saved-seat rejoin, and a compact lobby. Lobby rows
show each seat and connection state. Hosts get Setup and Start, guests get View
setup, and disconnected-seat removal appears beside that seat. Setup preserves
the room's current board and rules. Inline feedback covers connection and join
errors. The visual style uses the existing stone panels and gold accents.

A custom HTML shell shows the gold gate, game title, actual download progress,
and Preparing status through the first rendered menu frame. The default engine
boot image is suppressed. A failed engine download shows an actionable message
and Retry. The shell supports reduced motion and accessible progress labels.
The boot PNG is derived from the project's editable gate pixel artwork. Both
the package and splash use content-hashed URLs, including a fix for returning
browsers that had cached the former engine splash.

The full pinned Godot validator passed with a new online-menu suite covering
Create/Join, chosen player count, invite prefill, saved-seat visibility,
connection gating, host/guest permissions, seat removal, preserved setup, and
layout bounds at 800×600, 1280×720, and 1920×1080. The web image built and full
two-player and five-player network matches passed through staging nginx.
Browser checks reviewed the entry/lobby at the planned sizes, created a two-seat
room, joined it through an invite, confirmed guest-only controls, and exercised
inline invalid-room feedback. A local slow-download proxy verified progress
and the transition into the menu, and a missing-engine fixture verified Retry.
The deployed public loader requests `index.27d2673862ea2b31.pck` and
`index.boot.fdee58e380590831.png`. Public browser checks confirmed the gold gate
on the branded loading screen, successful startup into the menu, and the new
Create/Join interface. Only `game-web` was recreated for this release. The
multiplayer service retained its existing instance and in-memory rooms.

## Public online multiplayer release — 2026-11-30

Private online Dice Expedition rooms are deployed at
[play.dalioprojects.com](https://play.dalioprojects.com/). The public web origin
proxies `/multiplayer` through nginx and Cloudflare to the headless Godot 4.7.2
service. The final public loader requests `index.dacafa05d1ebdba8.pck`, matching
the deployed web container. The multiplayer service was subsequently updated
with the verified closing-socket broadcast fix.

Play Online supports private links/codes, two to five human seats, full host
rules and generated/custom boards, host start, recipient-specific hands and
Pickaxe choices, event playback, and saved-seat rejoin. Hosts can release
disconnected guest seats before launch. Reconnect uses the current seat's token
and exponential retries, and browser refresh can resume the last saved seat.
Online setup hides bot options and the balance study. Configuration review
shows a board legend and labeled rule values. The server supplies actor identity
and keeps gameplay seeds, decks, RNG states, and other seats' private data on
the server. Public combat retains rolled totals while hiding private bonuses.

### Verified release checks

- `sh tools/validate.sh` passed on pinned Godot 4.7.2 after the final code change,
  including room privacy, Pickaxe ownership, invalid setup/commands, atomic stale
  rejection, and server entry-point compilation.
- Both Docker targets built. Complete two-player and five-player matches passed
  through staging nginx and the final public `wss://play.dalioprojects.com/multiplayer`
  endpoint. Each suite verifies seat resumption, wrong-seat rejection, command
  revisions, identical final public states, and absence of server secrets.
- The public browser created a five-seat room, applied an authored custom board,
  two rounds and 10 starting Energy, and launched with four independent test
  clients. The host moved, drew two private empty cards, refreshed, and rejoined
  Player 1 at the same farm with 7 Energy and the site marked used. The browser
  then returned to Surface and completed both rounds with the other four seats.
  The rendered results showed all five players tied at zero gold.
- Solo play launched in the browser with the isolated multiplayer service stopped.
  The existing headless screen suite covers pass-and-play.
- A final disconnect log check found and fixed broadcasts to closing sockets.
  After redeployment, the complete public network suite passed again and the
  server log contained lifecycle messages with no script or socket errors.
- The public game and public lab returned HTTP 200, and `/api/config` on the game
  returned 404. Public and private lab containers and the tunnel retained their
  existing running instances. Isolated staging containers were removed.

### Operating limits

Rooms live in server memory and end when the multiplayer service restarts. The
Mac and Docker tunnel must stay running. Capacity is bounded at 20 rooms and
100 connections. Idle lobbies expire after 30 minutes, active games after 60
minutes without a move, and completed results after 15 minutes. Browser storage
retains the most recently joined seat, so each person should use their own
browser profile/device. The saved token allows rejoin from that browser.

## Dice Expedition combat dice

When the combat dice settle, the top faces light up and their values
appear at the start of each calculation. Opposed rolls pause on those
values before showing bonuses or enemy attack values and comparing totals.
`sh tools/validate.sh` passed on Godot 4.7.2. The screen suite verifies
that the highlight stays hidden while rolling and that both the settled
highlight and the label match the committed face. Windowed boss exchanges
were reviewed at 1152×720 and 1920×1080.

## Dice Expedition cave clearance and action bar

The dungeon floor sits below the deepest board terrain. The side walkways,
arches, and rock formations clear the board and its card stacks. The
bottom bar shows the active player and Energy alongside color-coded slots
for exploration, equipment, trade, and combat. Slots show draw counts and
costs and wrap at narrower widths. End Turn has a dedicated position.

`sh tools/validate.sh` passed on Godot 4.7.2, including a regression check
that the floor mesh clears the deepest terrain. Windowed Compatibility
checks at 800×600, 1152×720, and 1920×1080 covered the oblique overview,
an orbit close-up, and top-down framing. Seven actions fit in one row at
both desktop widths and wrapped to two rows at 800×600. A pointer click
on Buy Sword submitted exactly one purchase.

## Dice Expedition board-side cards and generated maps

New solo and pass-and-play matches generate mines, farm counts, and
underground shop locations from the match seed. The Surface Exit and gate
positions stay fixed. Match Setup previews the seed and offers an editable
custom board and the fixed preset. Loaded journals restore their saved
layout.

The board has one clickable 3D stack per zone. At a usable site, its marker
and stack glow and the bottom bar offers Draw with the cost and card count.
Committed human draws flip beside the stack. Bot cards stay face down.
Tile hover shows location and site type. The bottom bar holds the turn
controls, with the hand, standings, and log under Details. Camera
controls work under in-game overlays and during playback, while text
fields keep editing keys.

`sh tools/validate.sh` passed on Godot 4.7.2. The rules suite checked 100
generated seeds for site counts, starting distances, connectivity, RNG
independence, and save replay. The screen suite covered keyboard camera
movement with HUD, dialog, and combat focus, a click on the 3D stack,
one-card farms, Shovel, Pickaxe, bot privacy, and playback parity.
Windowed Compatibility checks on Apple M5 at 1152×720 and 1920×1080
confirmed Home framing, generated map preview, stack clicks, and card
reveals. The turn bar measured 96 px with a Draw action and 52 px during
draw playback.

## Previous Dice Expedition Controls and sidebar release

The match sidebar opens a Controls reference for play and camera input.
Mine and Farm show their Energy cost and draw count. The round label
shows the boss's current zone, and the log records resolved rolls and
collapse results. The Mine/Farm Risk preview, Exit estimates, and boss
countdowns and advance odds were removed from live play.

`sh tools/validate.sh` passed on Godot 4.7.2. The screen suite covers
the one-card Farm, resolved boss feedback, and bot turns waiting while
Controls is open. Windowed checks at 1152×720 and 1920×1080 reviewed
the sidebar and dialog, opened Controls by click, dismissed it with
Escape, and verified restored focus and board input.

The updated Web export is deployed on [the public game](https://play.dalioprojects.com/)
and [localhost](http://localhost:8765/play/). The game loader requests a
package named by its content hash, and the public origin revalidates cached
files. The public browser build was verified by starting a match, opening
Controls, and closing it with Escape. Both origins served the same package
checksum, both Balance Lab sites responded, and the local studies volume
remained attached during deployment.

## Balance Lab dashboard

The public and private Docker dashboards use a shared responsive layout
with grouped presets, a persistent desktop run button, collapsible phone
settings, and a first-run prompt. Metric cards and charts appear when the
first simulation completes. At 390 px, the public preview completed a run
through the collapsed settings layout with no horizontal page overflow.
The deployed HTTPS lab completed a two-game run, displayed its charts and
replay, and enabled player CSV export. Its saved-study endpoint still
returned 404. The Godot validator and all 157 Python tests passed.

## Public game and stateless Balance Lab

Docker Desktop lists the game and lab containers as `public-game-1`,
`public-lab-1`, and `private-lab-1`. Compose pins these container names.
After the in-place rename, both HTTPS sites and the local lab responded,
and the private lab still mounted its existing studies volume.

The public Godot origin exports only static game assets. The public
Balance Lab uses its own read-only container with no volumes and no
request logs. It accepts editable simulations, replays, and client
downloads. Jobs are capped at 100 games, five players, and 30 rounds.
Results expire from memory after five minutes. Saved studies and
advanced searches stay in the original private Balance Lab. The tunnel
network reaches only the two public origins.

The Godot 4.7.2 validator and all 157 Python tests passed. A browser run
completed a two-game simulation and enabled the CSV export. The
container checks verified that the game has no simulator API, the
public lab rejects saved-study requests, and the public network cannot
resolve the private lab. The Cloudflare tunnel is healthy and serves
[the game](https://play.dalioprojects.com/) and
[the public lab](https://lab.dalioprojects.com/) over HTTPS. The game
reached its menu and a two-game public simulation completed with CSV
export enabled. Both public endpoints returned 404 for the private
routes tested. See the [deployment instructions](../deploy/cloudflare/README.md).

## Opposed combat and Docker website

The default Godot match and Python browser preset use simultaneous
opposed rolls. A tie leaves both pools alone. Otherwise the loser takes
the difference, with Shield reducing the hit to a minimum of one.
Godot version 4 and Python version 6 saves record the combat mode.
Earlier saves retain their original resolution and RNG order.

Godot 4.7.2 passed the full validator and Python passed 155 tests.
A cross-engine check compared 180 exact odds cases across the nine
profiles, including Shield, Sword, Grenade, and zero starting Energy.
The largest absolute difference in probability or expected loss was
less than one millionth.

Docker Compose built the pinned Web export and started one site on
localhost:8765. The browser playtest moved to a farm, drew a monster,
and rolled 6 against combat value 2. Only the monster lost 4 HP.
The Python simulator on the same site completed a 100-game run with
the opposed preset. The build and restart commands are in [the project
README](../README.md#run-both-apps-in-docker).

## Dice Expedition arena dice and combat pacing

Every monster fight, boss fight, and duel plays in the encounter arena.
The dice drop, bounce, and settle on their committed faces between
the fighters. Dice, gear bonuses, and Shield blocks build the equation
inside the arena. Fighters lunge and recoil, damage floats above the
defender, and the gauges drain with the impact. Humans advance fights
they initiate one exchange at a time. Bot-initiated fights use the same
animation and return to the board automatically.

Windowed captures at 1152×720 and 1920×1080 covered the die drop,
bounce, arithmetic, counterattack, and automatically played bot duel.
`sh tools/validate.sh` passed on Godot 4.7.2. The screen suite checks the initial gauges, the physical face that
settles upward, the order of the counter's arithmetic, automatic bot
playback, and whether skipping a die in flight preserves the match,
RNG, deck order, and log.

## Dice Expedition encounters and dungeon presentation

Human-initiated fights open a close-up with the active prospector and
their opponent. Roll reveals one committed exchange, including gear,
Shield block, and net damage. Continue returns to the pending event
sequence. Three clickable zone decks show public remaining counts
and glow when the active human can draw. Shovel and Pickaxe use the
same reveal sequence. The 15-round preset and save format are unchanged.

The board opens close to Surface inside the refitted cave. Masonry,
arches, and lanterns frame the board. Home returns to the overview.
Audio has independent mute and volume for the cave loop and nine
original effects. The editable synthesis source and provenance are in
[the audio asset directory](../assets/dice_expedition_audio/README.md).

Windowed checks at 1152×720 and 1920×1080 reviewed the opening, decks,
draw, encounter, damage and audio controls. Tile-center picking passed
all 60 tiles in both oblique and overhead views at both sizes. All
nine cues and the ambience produced signal through CoreAudio.
`sh tools/validate.sh` passed on Godot 4.7.2 with macOS editor and
certificate access. A GUI input probe also verified clicking the
deck and Roll controls and pressing Escape midway through a roll.
The screen tests compare full, skipped and disabled playback for identical
match state, RNG, deck order, and log. They also cover private Pickaxe
choices, staged Shovel draws, duel bonus visibility, compact bot combat,
and continuing from boss victory to results.

## Earlier Dice Expedition camera and action feedback

Plus, equals, keypad plus and wheel up zoom in. Minus, keypad minus
and wheel down zoom out. Q/E and right drag rotate the visible board
during animations, bot turns and handoffs. Setup and confirmation
dialogs retain camera input boundaries.

Risk preview shows mining cost, available draws, Energy before combat,
starting-deck monster odds and the minimum Energy needed to reach the
Exit. Draws flip into view for the active human. Resolved dice, pawn
recoil and floating combat or banking totals play from committed events.
Skip animation settles the board and log to the same result as playback.

The Godot 4.7.2 validator passed, including keyboard and wheel zoom, orbit
with HUD focus, single-card Farm preview, draw privacy, and skipping move
and combat playback. Windowed review at 1152×720 and 1920×1080 covered
the preview, card reveal, fight, bank and the sidebar controls.

## Adjustable Dice Expedition bot lookahead

The Godot solo menu and Match setup and the Python simulator's Game
settings offer one to four planning turns. Standard uses the current
turn and the next refill. The estimate compares reaching a mine,
waiting for more Energy, surviving the draw, and banking the haul.
Saved settings keep the selected depth.

Across the same 30 Python Rolled Combat opening seeds, Zone 3 targets
fell from 127 of 150 before lookahead to 55 of 150 on Standard.
Standard targeted Zones 1 and 2 on 63 and 32 openings respectively.
In 30 complete native matches per level, Standard bots first mined
Zones 1, 2, and 3 in 86, 37, and 27 seats. Expert first mined those
zones in 60, 40, and 50 seats. A 100-game mixed-depth Python run per
preset showed that head-to-head win rates did not consistently rise
with search depth.

All 153 Python simulator tests and the Godot 4.7.2 validator passed.
The Godot difficulty selector was reviewed at 1152×720 and 1920×1080.

## Dice Expedition parity across Godot and Python

New Godot matches use the Python Treasure presets. The save tests
verify that older native saves replay with their original decks.
The Python adaptive policy now assigns 20 personality combinations
from five styles and four traits. It reproduces the lineup and close
choices from the seed and revision, and shows the style and trait in
Explorer. Fixed-depth routes keep their explicit assignments.

On 100 matched native games from seed 20671125 with a stride of
104729, the native deck update moved draws per game from 1.61, 7.78
and 8.45 to 3.22, 7.36 and 8.37 in Zones 1–3. In Python, 150 games
per preset from seed 20281125 drew 17.61, 8.64 and 11.61 with the
default Dice preset, and 6.49, 4.26 and 7.96 with Rolled Combat.
Rolled-combat Duelists started 219 of 330 duels, and Boss Hunters
made all four boss attempts in this sample. Bankers made the most
deposits in both Python presets.

## Python Dice Expedition treasure balance

The default Dice and rolled-combat presets use 15 Treasure cards worth
4–5 gold in Zone 1 and 23 worth 3–6 in Zone 2. Zone 3 keeps its 28
Treasure cards worth 8–12. Monster and Item cards retain their counts,
and all monster settings retain their existing values. The fixed-counter
comparison still loads its historical preset.

The earlier and updated decks each ran 150 five-seat games per preset
on the same map and seed series starting at 20281125. These are mean
cards drawn per game.

| Preset | Zone 1, before → after | Zone 2, before → after | Zone 3, before → after |
| --- | ---: | ---: | ---: |
| Default Dice | 0.07 → 19.48 | 7.01 → 8.47 | 15.61 → 13.31 |
| Rolled combat | 0.00 → 2.93 | 4.63 → 4.01 | 5.30 → 4.89 |

Zone 1 accounts for about 47% of default Dice draws and 25% of
rolled-combat draws. The regression test checks that each zone
supplies at least 15% of draws across a fixed batch for each preset.
All 149 Python simulator tests and the Godot 4.7.2 validator passed.

## Native Dice Expedition bot personalities — November 24, 2026

Standard solo games draw four different rivals from Banker, Delver,
Prospector, Duelist, and Boss Hunter. Each style has four secondary
preferences. The status panel shows the active bot's style. On the
same farm with 7 carried gold and 10 Energy, the Banker heads to the
Exit and the Delver keeps exploring. The setup tests cover all 20
assignments, deterministic choices, legal actions, and save continuation.
They also exercise a Duelist interrupting a dig for a favorable duel and
a Boss Hunter leaving a mine to prepare a boss fight.

Three scripted solo matches completed through the windowed game screen.
The Boss Hunter and Delver turn labels were readable in reviewed
1152×720 and 1920×1080 captures. The full Godot 4.7.2 validator
passed. An additional 20 custom bot games completed with one to five
seats, fixed and rolled combat, and starting Energy of 0 or 20.

The old and new policies each finished 1,000 five-bot games on the
default map. The paired seed series started at 20401124 and advanced
by 104729. Each new style appeared once per game and rotated through
the five seats. Scoring qualification was 95.3% for the old bots and
93.4% for the new bots. Mean banked gold rose from 5.39 to 8.41 per
seat. Zone 3 reach rose from 56.7% to 85.5%. Duels fell from 9,428 to
3,750. Boss challenges rose from 92 to 119 and boss wins from 49 to 65.

| Style | Win share | Qualified | Mean banked gold | Zone 3 reach | Duels | Boss attempts |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Banker | 14.9% | 93.8% | 7.47 | 86.7% | 382 | 22 |
| Delver | 19.8% | 93.7% | 8.11 | 87.3% | 436 | 16 |
| Prospector | 18.8% | 93.8% | 8.38 | 81.8% | 472 | 11 |
| Duelist | 25.8% | 93.6% | 9.64 | 83.6% | 2,033 | 18 |
| Boss Hunter | 20.8% | 92.3% | 8.45 | 87.9% | 427 | 52 |

Ties split the win share. Giving each seat equal weight kept style
win shares between 14.8% and 25.9%. Bankers made the most deposits,
Prospectors drew the most cards, Duelists started the most duels, and
Boss Hunters made the most boss attempts.

## Dice Expedition art pass — November 24, 2026

The launch scene uses original voxel-style art across its four depth
bands. Staggered, beveled pavers sit on layered masonry with exposed
bedrock ledges. The Surface has a mossy path, followed by sandstone,
blue-green slate, and violet basalt. Quarries have stepped walls and
ore insets. Capped stone walls divide the zones, and lantern light
marks each gate. Grout follows the terrain triangles where the slope
levels out in the final row. The pass also includes original site props,
five prospectors, a boss model, and a scene-local theme with pixel icons
for draw feedback, carried gold, and Pickaxe choices.

`sh tools/validate.sh` passed on Godot 4.7.2 with editor settings and
certificate access. Windowed review at 1152×720 and 1920×1080 covered the
menu, setup, results, board overview, overhead view, and close views of
the zone transitions and sites. Picking hit all 60 tile centers from both
oblique and overhead views at each resolution. Both runs verified that
the handoff clears private draw feedback and that rubble removal and boss
collapse settle correctly with animation on or off. Site labels are easiest
to read at play zoom in the smaller window. M6 retains its separate
tutorial, timing, and export acceptance checks.

## Native Dice Expedition combat — November 24, 2026

New solo and pass-and-play matches use the rolled monster profiles,
Sword and Shield progression, adjacent duels, and the fightable boss.
The HUD shows the boss at the threatened gate and the odds of its next
advance. Combat feedback shows the two dice, damage, block, and loss of
Energy. Setup's Enemies tab edits the nine profiles and previews exact
win odds. Balance reports count duels and boss attempts and wins.

The native Striker odds at 2 Energy matched the Python reference in all
three zones. Version 3 saves replay boss combat and duels from separate
seeded streams. Legacy version 1 and 2 saves retain fixed counters and
their original collapse rules.

The boss keeps the Python preset's 32 HP, six damage faces, and 35-gold
hoard. The native bot uses a 40% minimum estimated win chance. It considers
detours when equipped for the fight and ordinary banking would leave it
at or below the current leader. A bot already in range can take a
favorable fight when the hoard would put it in contention.

In 1,000 fresh five-bot matches on the default map, the boss was challenged
103 times and defeated in 54 games (5.4%). The study started at seed
20301124 and advanced by 104729 per game. Players finished on Surface
in 4,679 of 5,000 seats. The matches logged 9,467 duels. These figures
describe Godot's strategy and seeded outcomes.

The pinned Godot validator passed. Tests cover legal and rejected
combat commands, rolled damage, the skipped counterattack on kills, duel
loot and forfeited turns, boss healing and gate movement, early scoring,
profile edits, and save replay. Windowed captures of the boss marker,
profile editor, and combat feedback passed image checks and were
reviewed at 1152×720 and 1920×1080.

## Rolled enemy combat — November 24, 2026

The Python Combat playtest now uses editable Striker, Balanced, and Tank
profiles in every zone. Surviving monsters and the boss roll their own
counterattacks. The browser displays exact fight odds and the damage,
Shield block, and Energy lost in replay. The fixed-counter preset remains
available for comparison.

The benchmark starts at 2 Energy after mining, one above the median
observed in 120 earlier playtest matches. All three Striker profiles
met the 7-point tolerance around 20% / 50% / 75% wins with no gear,
a same-zone Sword, or a same-zone Shield. Against Tanks, Sword-only wins
were 10–13 points higher than Shield-only wins. Against Balanced monsters,
the two single-gear rates were within 8 points.

The nine boss candidates used 400 matched training games each from seed
20261124. The chosen 32 HP and 55% bot challenge threshold gave 30 kills
in training. At 6 Energy after paying to challenge, a Zone 3 Sword and
Zone 2 Shield give a 40.5% win chance, or 47.8% with an armed Grenade.

Each column below used 1,000 five-seat games from fresh seed 20271124.

| Metric | Fixed counter | Rolled counter |
| --- | ---: | ---: |
| Boss attempts / kills | 1 / 1 | 84 / 63 |
| Games ending in a boss kill | 0.1% | 6.3% |
| Duels / challenger wins | 8,374 / 7,507 | 7,438 / 6,587 |
| Sword / Shield purchases and upgrades | 2,885 / 3,370 | 734 / 797 |
| Total knockdowns | 11,772 | 10,036 |
| Players who finished on Surface | 98.96% | 93.18% |

Zone 3 Sword and Zone 3 Shield without a Grenade accounted for 32 kills
from 43 attempts. Zone 2 Sword with Zone 3 Shield and no Grenade accounted
for 30 from 38 attempts. The remaining three attempts produced one kill
with Zone 3 Sword, Zone 3 Shield, and Grenade. The study compares complete
presets, including their bot policies.

All 148 localhost simulator tests, 13 historical Tk tests, JavaScript
syntax checks, and the Godot 4.7.2 validator passed. Browser checks
verified the profile controls, calculated odds, and both combat dice in
the replay.

## Python Dice combat playtest — November 24, 2026

The Combat playtest preset adds full player duels and a fightable boss
that moves from gate to gate as zones close. A boss kill banks the hoard
and ends the match immediately. Python journals replay both combat actions
and still load version 1–3 saves. The browser run and replay showed duel
exchanges, gate movement, and the odds of the next advance.

Each row below used 100 five-seat matches on the no-cache map with the
same seed series starting at 20261124.

| Setup | Duels | Boss attempts / defeats | Finished on Surface | Killed by collapse | Mean score |
| --- | ---: | ---: | ---: | ---: | ---: |
| Prior Dice preset | 0 | 0 / 0 | 97.8% | 2.2% | 11.73 |
| Combat playtest | 875 | 0 / 0 | 99.0% | 1.0% | 6.63 |
| Moving boss only | 0 | 1 / 1 | 97.2% | 1.8% | 11.69 |
| Stress test with a Round 6 boss, 8 HP, 2 attack, and Round 15 bot retreat | 613 | 25 / 24 | 49.0% | 30.0% | 2.76 |

Boss combat works in scripted tests and the adjusted runs. The default bots
rarely take that fight with the starting playtest values. Their duel odds
use the opponent's public Sword, Shield, and Energy. The prediction assumes
zero bonus from the opponent's hidden Bow or Grenade.

The 140 localhost simulator tests, 13 historical Tk tests, JavaScript
syntax check, and Godot 4.7.2 validator passed. The combat tests verify
rejected actions, skipped turns, gate relocation, probabilities, healing,
deterministic replay, and immediate scoring when the boss killer loses or
ties on banked gold.

## Dice Expedition sculpted tiles — November 23, 2026

The 60 expedition tiles now have clipped corners, broad color facets,
layered sides, and stepped quarry bowls. The four depth bands have distinct
palettes. Beveled seams define the grid, and legal move diamonds have
dark borders. Home fits the full board when using the top-down camera.

The Godot 4.7.2 validator passed. Twelve windowed captures at 1152×720
and 1920×1080 passed image checks. Raycasts through all 60 tile centers
selected the expected tiles in the top-down test at both resolutions.

## Dice Expedition miniature art — November 23, 2026

Five color-coded prospectors now have faces, headlamps, packs, and distinct
headwear. Mines have ore carts, farms have depth-colored mushroom beds, and
the trading stalls, forges, bank chest, lantern gates, and rubble have their
own models. Sparse cave-floor details mark the depth bands. The models are
original Godot meshes with editable GDScript source.

The full Godot 4.7.2 validator passed, including the Dice Expedition tests
for tile picking, movement playback, and collapse. Overview and close-up
captures were checked at 1152×720 and 1920×1080. A custom board with a rock
beside the first farm was used to verify that clearing it hides the rubble.

## Dice Expedition desktop play flow — November 23, 2026

The opening menu starts solo against four bots, five-player pass-and-play,
custom games, or a saved match. Both quick starts use the Python no-cache
preset. The in-game HUD now shows costs and draw counts, a minimum Energy
estimate to the Exit, and boss timing. Public events remain visible across
turn handoffs. Results rank Surface survivors and show ties and each
unqualified seat's outcome. Players can review the final board or start again.

The Godot 4.7.2 validator passed. The screen suite verifies a projected
tile click, the private handoff, and a seeded 15-round solo match that
farms two cards, banks four gold, reaches ranked results, and starts a
fresh match. The menu, board, and results were inspected in windowed
captures at 1152×720 and 1920×1080 on Apple M5 with Compatibility rendering.

## Dice Expedition deck-aware bots — November 22, 2026

Godot opponents and regular Python Dice simulations choose available mining
sites from configured Treasure and Monster odds, expected gold, travel,
and combat risk. They check the remaining deck size and the return budget.
Godot Balance reports cards drawn per zone. Python keeps explicitly fixed
depths available for strategy comparisons.

With the default map, eight matched five-seat Godot games per setting drew
145 cards from Zone 2 under the preset, 240 when its 24 Treasure cards were
worth 30 gold each, and 36 when only one Treasure card was worth 30.
The Python runs drew 68, 203, and 19 respectively with their own seeds.
The full Godot 4.7.2 validator and all 130 Python tests passed.

## Dice Expedition solo play, feedback, and balance — November 22, 2026

Setup now launches one-to-five-seat matches with any mix of humans and
deterministic computer opponents. The Map tab paints sites and rocks and
moves all three gates. The Rules tab tunes the economy, shared decks,
combat attack, and boss timing. Version 2 saves carry the lineup and
rules and still restore version 1 games with their five-human preset.
Movement, retreats, ejections, card reveals, combat exchanges and cave
collapse use accepted events. Turning animation off during playback snaps
the board to the committed result.

Balance compares preset and tuned rules on the same map and seed series.
A 100-pair smoke run on the default map at seed 20261122 compared the
preset with a 3-Energy refill and one shared farm use per round. All
200 bot matches finished. Surface qualification was 95.8% and 93.8%,
and scored gold per seat was 11.35 and 16.74 respectively. This run
verifies the comparison pipeline for the shipped bot lineup.

The full Godot 4.7.2 validator passed. The new checks cover human-to-bot
handoffs, complete bot matches, invalid setup, custom save/restore, old
save migration, shared farm limits, matched comparison, and cancellation
of move and collapse playback. Setup, map editing, balance results and
combat feedback were inspected in desktop captures at 1152×720 and
1920×1080.

## Python simulator readability — November 22, 2026

The localhost balance lab's Python code now makes the match flow explicit
from bot action selection through turn handoff, boss resolution, and final
scoring. Dice deck setup, movement, mining, and combat use named intermediate
values and document the order of state changes. The lab README includes a
runnable seeded example and a guide to the code that produces its replay.

All 129 localhost simulator tests, all 13 Tk simulator tests, and the pinned
Godot validator passed. The README example ran successfully. Complete JSON
reports matched byte for byte before and after the refactor for 18 seeded
runs covering independent encounters, shared decks, and Dice variants.

## Native Dice Expedition — November 22, 2026

Godot’s main scene now runs the five-seat no-cache Dice preset as a local
pass-and-play match. The 3D board uses the preset’s gates, mines, farms and
shops. The action panel handles turn handoffs, personal cards, equipment,
item targets, mining, combat results, automatic banking, boss collapse
and scoring. One local save slot preserves the layout, accepted journal,
remaining deck order and RNG states. The earlier solo scene remains
available from the editor.

The rule and 3D input suites cover rejected commands, occupied tiles,
site limits, rock clearing, deck exhaustion, combat interruption, gear
payments, consumables, boss phases, tied scores and save continuation.
A separate comparison used the same starting decks and random outcomes
to replay 1,526 accepted commands in eight full Python and Godot matches.
Legal actions, per-seat state, decks, zone closure and winners matched.
The native seeded deal uses Godot’s RNG. Python journals and lab tooling
remain in the standalone simulator.

Windowed captures after moving and farming were inspected at 1152×720
and 1920×1080 on Apple M5 using Compatibility rendering. The Godot
validator and all 129 Python simulator tests passed.

## Farm counts and movable gateways — November 22, 2026

The map editor supports zero to 18 farms per zone and moves each gateway
across its boundary by clicking the wall or choosing a column. Farm-free
zones can use regular mines. Map distances and replays display every farm.
Generated map studies retain the source farm count in each zone.

All 129 Python tests and the Godot validator passed. Browser tests exercised
a farm-free layout, multiple farms in one zone, moving all three gateways,
simulation and replay. The Mac 1.1 image verified and ran a custom map from
its read-only bundle.

## Standalone Mac balance lab — November 22, 2026

The universal Mac disk image bundles the existing lab, portable CPython for
both architectures, and third-party license notices. It opens in a native
WebKit window and stores studies in per-user Application Support.

The disk image and ad-hoc signatures verified. Both app slices loaded the
lab and started its default simulation from the read-only image on Apple
Silicon, with the Intel slice running through Rosetta. A packaged Large Study
completed and wrote its checkpoint outside the bundle. The server stopped
when the launcher process exited. All 126 Python tests and the Godot
validator passed. No Developer ID or notarization was available for this build.

## Expanded manual target search — November 22, 2026

Manual search offers 40 targets and 102 selectable rules, with options filtered
by ruleset. Searches can aim near a value, meet a minimum, or stay under a
maximum. New targets include first-bank timing, mine and Surface qualification
by zone, equipment use, and deck reserves. Searches skip illegal rule
combinations and compare each finalist with the baseline on fresh seeds.
Shared-deck results use complete games.

All 126 Python tests and the Godot validator passed. A browser run verified
the deck reserve goal, illegal deck combinations, fresh-seed baseline,
applying a finalist, and filtering targets after a ruleset change.

## Large Study — November 22, 2026

Settings search supports linked rules, generated and saved maps, exact Treasure
profiles, four opponent mixes, deterministic policy retuning, and separate
screening, refinement, and validation seed blocks. Results show three balance
tradeoffs, screening heatmaps, and paired holdout comparisons. The server
checkpoints completed rotations locally and exports both study JSON and
per-match CSV.

The default Energy and farms template completed 12,300 matches across 72
setups, with six finalists and the current setup in fresh-seed validation.
The browser passed preview, pause and resume, both exports, and applying a
generated map with its exact Treasure profile. All 123 Python tests passed.

## Settings search presets — November 22, 2026

The localhost lab now has 20 preset searches alongside manual target search.
The current configuration and each variant use matched seeds across fixed and
adaptive routes, with a lone shallow farmer and rotating shallow competition.
The baseline and up to three finalists get a separate seed block. The tab
shows route, economy, deck reserve, combat and estimated timing results and
can apply a finalist's settings and map to an Overview simulation.

All 20 presets completed 2,088 simulation games in a smoke run with three
screening and three fresh games per matchup. The 118 Python tests and
`sh tools/validate.sh` passed. The test preset retains its existing rules.

## Opening Energy and farm placement — November 22, 2026

The no-cache preset now starts players with 4 Energy. The 2-Energy
refill, farm and mine prices, and the 2 / 9 / 24-step farm locations
are unchanged. `tune_farm_routes.py` screened opening Energy and changes
to the shallow and deep farm sites, then checked finalists in both
five-seat lineups with 120 new matched games per policy and lineup.

| Fixed-route lineup | Opening Energy | Zone 1 mean | Zone 2 mean | Zone 3 mean | Zone 3 banked after mining |
| --- | ---: | ---: | ---: | ---: | ---: |
| One shallow farmer | 2 | 17.22 | 18.10 | 11.36 | 57% |
| One shallow farmer | 4 | 18.88 | 19.49 | 12.80 | 64% |
| Rotating route counts | 2 | 12.35 | 17.08 | 10.82 | 52% |
| Rotating route counts | 4 | 13.29 | 18.46 | 12.82 | 63% |

Across both adaptive lineups, Zone 3 mining increased from about 50% to
56% of seats. Farm draws rose from 6.9 to 7.7 per seat. The deepest
fixed route retained the highest average winning score. Moving the
Zone 1 farm off the lane with 3 starting Energy dropped the lone
farmer's split-win share to 1.7% in the holdout, so the site stayed put.
The total share mining below Zone 1 remained 80% in these adaptive
lineups with one fixed shallow seat.

Reproduce with `python3 outputs/local_web_simulator/tune_farm_routes.py --games 120 --seed 4195819 --both-lineups --variants reference large-opening-pool deep-two-steps-closer opening-energy-and-shallow-off-lane`.

## Viewer cleanup and development metrics — November 22, 2026

The localhost viewer starts with the current five-seat no-cache preset.
The Overview leads with qualifying score, Surface finishes, and first
deposit timing. Zone activity shows actual entry and mining rounds,
average and 95th-percentile cards drawn, cards left, and deck exhaustion.
The resource table separates walking, mining, combat and collapse Energy,
shop costs, and lost or disqualified gold. The dice equipment table
shows Sword, Shield and Boots purchases and realized use.

Earlier rules and experiments remain accessible through the ruleset
selector and Rules. Inactive settings are hidden for the selected ruleset.
Replay shows the traversed path and keeps detailed combat rolls expandable.
CSV export preserves fields that appear only in later actions.

In the 100-game startup batch with default bots, 253 of 500 seats finished
on Surface with zero gold. Zone 2 had zero mining draws and no zone deck
emptied. Use Strategy balance to compare assigned and adaptive routes
separately from this default-bot overview.

All 114 Python tests and the pinned Godot validator passed. Headless
Chrome verified desktop and mobile layouts, the current preset, legacy
mode switching, the Strategy balance study, replay, and both CSV exports.

## Strategy balance dashboard — November 22, 2026

The viewer's **Strategy balance** tab loads the current five-seat preset
and runs matched fixed and adaptive lineups. Both keep one strict shallow
farmer. It reports baseline-role scores and wins, approximate game-cluster
95% intervals, the entry-to-Surface funnel with milestone timing, reasons
for adaptive goal changes, and paired Sword, Shield and Boots payoff.
Export includes the map, settings and seed used.

The current preset was rerun on 100 matched games per lineup and policy
at seed 20261117. The fixed lone-farmer baseline averaged 17.67, 18.19
and 10.93 gold by depth. Fixed rotating route counts averaged 12.38,
17.84 and 10.82. Zone 3 had the highest average winning score in both
fixed lineups. In the lone-farmer matchups every Zone 3 seat mined there
and 58.5% banked afterward. With adaptive opponents, the baseline Zone 3
cohort averaged 14.89 and was free to change destinations. A paired
Zone 3 Boots policy gained 6.12 gold over no purchase with an approximate
95% margin of ±2.37. These results reflect the tested policies.

All 113 Python tests, JavaScript syntax, and the Godot validator passed.
Headless Chrome verified preset loading, study completion, lineup and
funnel switching, export availability, and mobile table containment.

## Whole-Energy movement — November 22, 2026

The no-cache preset charges 1 Energy per Move for a destination one or
two walking squares away. Boots increase reach to four squares and a
Speed Potion doubles the next Move's reach. Gates and rocks constrain
the path, and players may pass occupied squares but must land on an
available square. Site effects along the shortest path still resolve.
Walking metrics and tabletop timing count squares traveled.

A seeded five-seat run verified all 77 Move commands charged exactly
1 Energy and replayed to the same observation. The earlier 286-command
journal also replayed with its original movement rules.
All 107 Python tests, JavaScript syntax, and the Godot validator passed.

## Gold-value shop payments — November 22, 2026

The no-cache preset charges 1 gold for starter Sword and Shield and 2
gold for Boots or a blacksmith upgrade. One card can cover a purchase,
with its unused value retained. The shop spends carried gold first and
banked gold second. Coupon reduces the price by 1 gold. Other dice
configurations and older journals continue to use card-count prices
unless gold prices are enabled.

All 104 Python tests, JavaScript syntax, and the Godot validator passed.
A complete five-seat match with
gold purchases restored from its command journal with identical balances,
and the original 286-command blind replay restored with the same winner.

## Equipment tuning — November 22, 2026

In the previous equipment study the five-seat no-cache preset sold starter Sword and Shield for
one Treasure card each and Boots for two. Marked underground shops can
sell starter Sword and Shield. Surface still has the only Boots supply.
Sword damage is +2/+3/+4 with this preset's equipped-Sword bonus.
Blacksmith upgrades remain two cards and Shield absorption is unchanged.
The two new dice settings default to off for other configurations and
earlier journals. The original 286-command replay still restores.

The confirmation run used 160 matched games per route and purchase
policy across two seed blocks. Zone 1 Shield reduced knockdowns from
0.29 to 0.20 per game and reduced mean score from 18.21 to 17.77.
Zone 2 averaged 19.84 without gear, 19.67 with field Shield and 19.45
with field Sword. Zone 3 Boots averaged 12.96 and 23.3% fractional
wins, versus 10.78 and 13.8% without gear. The paired score gain was
2.18 gold with an approximate 95% margin of ±2.34. Zone 3 field Sword
and Shield cost almost eight gold on average when purchased and scored
below the control. A pilot moved the Zone 2 blacksmith toward the farm,
but the map was kept after the more frequent purchases scored worse.

Reproduce with `python3 outputs/local_web_simulator/tune_shop.py --modes field opening --recommended-modes --seeds 5729191 9034709 --games 80`.
All 103 Python tests, JavaScript syntax, and the pinned Godot validator passed.

## First shop purchase study — November 22, 2026

`outputs/local_web_simulator/tune_shop.py` varies one seat's first
purchase against four fixed no-purchase routes. Trials match seeds and
rotate the tested seat. The current no-cache map, Treasure ranges, and
50-card decks are used without rule changes. The baseline study used 200
five-seat games per route and policy across two seed blocks. Purchases
were tested both during early shallow farming and during normal banking.

| Route | No purchases | Shield opening | Sword opening | Boots opening |
| --- | ---: | ---: | ---: | ---: |
| Zone 1 | 18.15 | 15.17 | 14.41 | 13.85 |
| Zone 2 | 19.42 | 17.24 | 15.65 | 17.52 |
| Zone 3 | 9.82 | 2.87 | 2.87 | 9.50 |

Scores count underground finishes as zero. Opportunistic Shield was
Zone 1's best current-price purchase policy at 16.50 and cut knockdowns
from 0.305 to 0.150 per match. An opening trip for Shield or Sword led
only 28.5% of Zone 3 seats to mine their intended zone, against 100% for
the no-purchase route. Three-card opening Boots raised Zone 3 win share
from 9.4% to 14.8% in the first two blocks, but lowered it from 22.8% to
19.2% on the separate 180-game seed block at seed 6427141.

A 120-game discount screen used prices 1/1/2 for Shield/Sword/Boots.
One-card Shield was close to score-neutral in Zone 1. A separate
180-game matched comparison held Sword and Shield prices at 2 and
varied Boots. At two cards, Zone 3 Boots scored 14.88 versus 12.98
without gear and 11.89 at three cards. Win shares were 25.2%, 22.8% and
19.2%. The +1.90 score estimate versus no gear had an approximate paired
95% margin of ±1.96 gold. Two-card Boots still cost 1.96 score in Zone 1
and were near neutral in Zone 2. Prices stayed at 2/2/3 for that study's
baseline preset.

All 102 Python tests, the pinned Godot validator, and the shop study
smoke checks passed. The study measures purchase policies with fixed
opponents and intended depths.

## Round limits and action timing — November 22, 2026

`outputs/local_web_simulator/tune_turn_length.py` estimates tabletop time
from accepted actions and combat exchanges. It reads the selected
no-cache preset, assigns configurable seconds to planning and actions,
and counts boss resolution once per round. These are estimates and
include no setup or teaching time. The script does not enforce a timer.

Seed 8358127 produced a 31-gold Zone 3 win and an estimated 40.75-minute
match. Seed 27419381 produced a 22-gold Zone 2 win and a 39.78-minute
match. Across 100 games per seed block, 15 rounds averaged 40.6–40.7
minutes, a 31.5–31.6-second player turn, and a 55–57-second 95th percentile
player turn. Zone 3 reached Surface 95% of the time in both blocks.
With 14 rounds and a tighter policy return buffer, it averaged 37.9–38.1
minutes and Zone 3 reached Surface 91.5–92.5% of the time. The 16- and
18-round matches averaged about 43 and 47 minutes with the same boss
schedule. The recommended settings are 15 rounds and a 60-second
per-player pacing target with flexibility for a combat already underway.

Reproduce with
`python3 outputs/local_web_simulator/tune_turn_length.py --seeds 8358127 27419381 --games 100`.
Add `--rounds 14 --deep-slack 2` for the shorter-round sensitivity check.
All 102 Python tests, action-timing smoke checks and the pinned Godot
validator passed.

## Zone 1 middle-score tuning — November 22, 2026

The `deep_upside_no_cache.json` preset lowers Zone 1's Treasure range
from 2–5 to 2–4. The map and the deeper zones' ranges are the same as in
the site study. In a fresh 300-game block per lineup at seed 1267913, mean
scores for Zones 1, 2 and 3 were 18.16, 19.38 and 11.24 with one shallow
farmer and 11.79, 19.67 and 11.51 with rotating route counts. The mixed
lineup's 0.28-gold gap between shallow and deep scores is small. Zone 3's
average winning score remained highest in both lineups.

Reproduce with `python3 outputs/local_web_simulator/tune_sites.py --maps short-bank-mid-mines --cache 0 --zone1-treasure 2 4 --seed 1267913 --games 300 --both-lineups`.

## Site placement and deep cache — November 22, 2026

`outputs/local_web_simulator/tune_sites.py` compares farm and mine
locations on matched seeds, with and without the Zone 3 cache. The
selected `short-bank-mid-mines` layout keeps the original gates and puts
the farms 2, 9 and 24 walking steps from Surface. The Zone 1 farm and
nearest mine swap squares. The Zone 2 farm sits at its entrance, with
regular mines on both adjacent approaches. The Zone 3 sites stay in their
original locations.

In 180 paired five-seat games at seed 7230809 with one shallow farmer and
two entrants per deeper route, the selected map with no cache had average
scores of 19.39, 19.11 and 11.38. Per-seat fractional wins were 26.9%,
20.0% and 16.5%. Average scores when winning were 26.06, 24.58 and 27.76.
Turning the six-gold cache back on increased Zone 3's mean to 15.08 and
its per-seat win chance to 22.4%. The no-cache ranking held on a separate
200-game seed block. With rotating route counts Zone 2 led on wins, and
Zone 3 remained between the other routes on win chance with the highest
winning score.

The tested layout and settings are available in
`outputs/local_web_simulator/playtests/deep_upside_no_cache.json`.
Load it through the viewer settings import or pass it as the agent CLI
create config. The original study used Treasure ranges 2–5, 2–6 and 8–12.
The preset retains the
Zone 3 entrance tonic. The default map is unchanged. The preset was
checked against the study configuration. All 102 Python tests and the
pinned Godot validator passed.

## Treasure range strategy search — November 22, 2026

`outputs/local_web_simulator/tune_treasure.py` screens ten range sets,
tunes each depth's route policies on matched games and checks the strongest
settings on fresh seeds. The search explores five policies per depth with
one best-response sweep. Policies vary banking thresholds, return
buffers, gear purchases and alternate-mine use.

The recommended simulation preset is Zone 1 **2–5**, Zone 2 **2–6**,
and Zone 3 **8–12**. In 180 five-seat confirmation games with one Zone 1
farm-and-bank seat, average scores were 18.40, 17.46 and 15.87 by depth.
Split-win probability per entry was 16.1%, 12.6% and 29.3% respectively.
When seat allocation rotated which zone had one entrant, the same ranges
averaged 12.14, 17.86 and 15.15. Zone 1 farm contention still matters.
Widening Zone 3 to 8–14 increased its 90th-percentile score in both seat
mixes. The simulator defaults are unchanged.

Run `python3 outputs/local_web_simulator/tune_treasure.py --confirm --holdout-games 180`
to reproduce both seat-mix comparisons. The Python suite and required
Godot validator passed, and the confirmation CLI passed a smoke run.

## Dice deck balance — November 22, 2026

New dice matches use the [per-zone card counts and Treasure ranges](GDD.md#dice-expedition-in-the-python-simulator).
The balance lab exposes Monster and Treasure counts, with fixed Item
counts and Nothing filling each 50-card deck. Earlier dice journals
keep their original deck mixes and saved values.

A fixed-policy screen compared six deck configurations over 60 five-seat
games each starting at seed 1942001. A 100-game holdout starting at seed
7091221 compared the previous defaults and three candidates. Both paired
seed sequences use the simulator's per-game seed stride and rotate one
Zone 1 farm-only seat, two Zone 2 seats and two Zone 3 seats. The shallow
seat banks at 5 carried gold or late in the match. Deeper seats target
their zone's farm, use regular mines when the farm is occupied, and
retreat according to Energy and time remaining. Map, Energy, boss and
prices were held fixed.

| Holdout route | Previous mean score | New mean score | New Surface finish |
| --- | ---: | ---: | ---: |
| Zone 1 farm and bank | 18.84 | 13.49 | 90% |
| Zone 2 | 10.97 | 16.57 | 98.5% |
| Zone 3 | 6.99 | 11.15 | 97.5% |

Scores count underground finishes as zero. The selected mix produced the
smallest range of mean scores among the configurations retested on the
holdout. Zone 2 now leads the fixed-policy comparison. The study assigned
route depths, so it measures payoff when players pursue those routes.
Voluntary depth choice still needs a fresh blind playtest.

All 102 Python tests, the JavaScript syntax check, and the pinned Godot
validator passed. The original blind match replay reproduced all standings
after 286 commands.

## Dice mining and Energy tuning — November 22, 2026

New dice matches charge 1 Energy for one card at a regular mine and 2
Energy for two cards at a farm. Adjacent rock clearing uses the regular mine
price. The viewer and CLI configs expose separate starting Energy and later
round refills. Both defaults are 2. The original five-seat, 286-command
journal still replays with the same standings.

A screen of 40 matched five-seat games per setting rotated two shallow,
two middle and one deep automated route. With 2 starting Energy and a
refill of 2, mean scores were 3.35, 2.35 and 5.92 by depth. With 3 starting
Energy and the same refill, they were 4.29, 2.12 and 6.00. Raising only the
refill to 3 produced 8.18, 4.38 and 3.17. These are fixed-policy results.
Starting at 3 with a refill of 2 gives a player enough Energy for an opening
trip to the nearest regular mine and back if combat costs zero. It is a
candidate for the next blind test.

All 101 Python tests, the JavaScript syntax check, and the pinned Godot
validator passed.

## Dice combat and depth balance — November 22, 2026

The Python viewer defaults to dice rules. It starts players at 2 Energy
with 2 per round, half-Energy steps, a cap of 10, and open zones. Only
mining draws. At the time of this study, all mining sites cost 2 Energy.
Combat rolls are private
until resolved, and Energy defeat loses the carried hand and pushes the
pawn back. Banking at the Surface Exit is automatic and repeatable.
Surface shops and zone Blacksmiths accept carried or banked cards. The
agent CLI exposes the mode with `create --dice-rules`. Older journals
retain their encounter rules.

`outputs/local_web_simulator/tune_dice.py` screened HP, prices, and
treasure ranges in that order. It rotated two Zone 1 farm-spam seats and
one seat each for the Zone 2 and Zone 3 routes. On 200 holdout games at
seed 1942001, the selected defaults produced:

| Route | Players | Mean banked | 90th percentile | Surface finish | Zero score |
| --- | ---: | ---: | ---: | ---: | ---: |
| Zone 1 farm spam | 400 | 4.06 | 9 | 100% | 31.25% |
| Zone 2 | 200 | 3.13 | 9 | 100% | 53.0% |
| Zone 3 | 200 | 5.37 | 16 | 92.5% | 53.5% |

The starting ranges averaged 2.56, 2.89 and 5.27 respectively on the same
seeds. The selected HP ranges are 1–3, 4–6 and 7–11. Treasure ranges are
2–5, 2–6 and 3–7 in that study. The tested starting prices remain in place. These are
results for fixed automated strategies, with no fresh blind-agent run.

Verification covers seeded card stats and replay, exact-cost movement
and mining, occupied tiles, rock clearing, dice and equipment, defeat,
repeat banking, shop currency, private hands, and final eligibility.
All 99 Python tests, JavaScript syntax and the pinned Godot validator
passed. The localhost viewer completed four dice-mode games through
the HTTP API.

## Shared zone decks — November 21, 2026

The Python viewer now defaults to three shared 50-card decks using the
specified Monster, Treasure, Nothing and Item counts. Players draw without
replacement and fight a monster as soon as it is drawn. A knockdown stops
the batch. Move and Mine are the primary player inputs and automatic Combat
appears in replay. The ten item types, private Treasure hands, Sword and
Shield upgrades, and Boots purchases run through the match resolver.
The CLI offers the same rules with `create --shared-decks`.
The earlier independent model remains selectable, including for older
match journals and the Action EV audit.

The new mode uses explicit playtest defaults for item copies, Nothing
slots, the three shield levels and upgrade prices. Monster card identities
are distinct within each zone and their stats use the editable zone HP
and attack. These defaults have not been balance-tested with blind agents.

All 90 Python tests, JavaScript syntax, and the pinned Godot validator
passed. Tests cover exact composition, deterministic draws and replay,
shared depletion, immediate combat, private Pickaxe choices, upgrade and
coupon pricing, energy effects, and item targeting. The restarted localhost
viewer completed a three-game shared-deck run through its HTTP API.

## Zone 3 combat and entrance tonic — November 20, 2026

The Python balance simulator now defaults Zone 3 monster attack to 3.
At the default combat settings one fight costs 9 Energy, or 7 with a
Cave Blade. Each player gets one Energy Tonic on their first discovery at
the configured Zone 3 gate, after the encounter. The tonic restores up to 3
Energy on a later action and uses the existing potion inventory. The web
replay shows and logs the reward. The Potions switch lets comparisons disable
the tonic independently of monster attack and random potion finds.
Older journals and web exports without the switch keep the reward disabled.

All 83 Python tests, the JavaScript syntax check, and the pinned Godot
validator passed. New tests cover combat affordability, a relocated gate,
a blocked entry, collection with all gear slots occupied, repeat visits,
and both current and legacy save continuation. The original 385-command
blind match also reproduced its saved standings.

A matched smoke comparison on the tested escape layout used 600 players
per condition at seed 957231 with the built-in deep route. The old rules
averaged 8.51 banked treasure, the attack change alone 8.81, the tonic alone
8.86, and both changes 9.20. Escape stayed near 71%. Zone 3 entry stayed at
53.83% because this fixed policy committed before experiencing either change.
This comparison measures the payoff for attempting the route. A fresh blind
playtest is needed to measure whether players choose to enter more often.

## Python agent matches — November 19, 2026

The current local web simulator can now host command-driven agent matches via
`outputs/local_web_simulator/agent_match.py` and `agent_cli.py`. Separate processes
share a saved match with zero-based seats, revision-checked commands, legal-action
lists, private observations, explicit extraction, shared end-of-round boss rolls,
and final survivor standings. The CLI locks a stable sibling file and replaces
saves atomically. Version-1 settings/layout/command journals reconstruct all
random streams and round transitions on reload. Existing automatic experiments
and Godot gameplay are unchanged. The
[agent play guide](../outputs/local_web_simulator/AGENT_PLAY.md) supplies setup,
the coordinator loop and a player prompt. No live sub-agent tournament was run.

Verification: all **80 Python simulator tests passed**, including 10 adapter/CLI
tests. New coverage includes invalid/malformed/stale/out-of-turn commands,
unchanged RNG on rejection, mining reset and purchase costs, zone opening,
knockdown handoff, shared boss timing, collapse deaths, extraction ties,
no-winner results, observation privacy/copies, a four-seat seeded full-match
save continuation, and separate CLI processes racing the same revision (exactly
one commit). `sh tools/validate.sh` also passed all pinned Godot 4.7.2 checks.
Initial sandbox runs blocked HTTP port binding and Godot certificate/settings
access; permission-enabled reruns passed. Evidence logs:
`/tmp/aoc-agent-python-tests.log` and `/tmp/aoc-agent-godot-validation.log`.
Godot match milestones remain open.

## Standalone balance simulator — November 18, 2026

### Local web balance lab

**Regular mines and joint balance.** Maps now distinguish one-card mines
from two-card farms, both limited to one activation per site per player each
turn. The balance run screened 146 settings across the Tested snake and
Original snake, including the final cache and gear refinements. Confirmation
used seeds 20341826 and 20351850, with 1,000 players per strategy, map and seed.
Both loadable finalists use 30% Treasure, 30% Monster, 10% Enhancement and
30% Nothing.

Strategy parity averaged 8.63, 9.82 and 9.11 banked treasure for mining,
gear and deep respectively. The weakest earned 87.9% of the strongest, with
76.8% escape overall. Deep missed the per-escapee lead by 0.09 treasure.
The deep rewards and gear variety alternative had an 83.7% score ratio and
75.8% escape. Deep led its next strategy by 0.46 per escapee. Effective gear
use ranged from 6.55% to 30.62%, versus 2.95% to 47.78% in Strategy parity.
On the Tested snake, the Strategy parity audit flagged the deep route's
first Zone 3 special farm at +1.41 banked treasure versus ending the turn.
The full report includes late retreat and one-item removal comparisons.
70 simulator tests and the pinned Godot validation suite passed.

**Deep cache.** First arrival at the Zone 3 farm awards six carried treasure.
It follows normal loot and extraction rules. The payout is editable under
Rewards. Map Lab compares the Zone 2 ceiling with Zone 3 attempts at zero and
the configured payout. On the tested layout with seed 20301163 and 4,000
players per condition, Zone 2 averaged 12.20 banked with 74.0% escape. Zone 3
without the cache averaged 12.70 banked with 75.53% escape. With the cache
it averaged 14.18 banked with 75.53% escape and 29.5% collected the cache.
The comparison holds simulated route preferences fixed. All 64 web simulator
tests passed. Godot import stopped on macOS certificate and settings errors.

**Action expected value.** The Action EV tab replays sampled choices against
explicit alternatives under matched seeds and shared boss schedules. The audit
reports use frequency, average banked treasure gained, a game-clustered loot
interval, and escape-rate change. In 200 games (800 players) of the tested 75%
setup at seed 20291190, Boots gained 6.97 banked treasure on average versus
deferring the purchase, and the first Zone 3 farm gained 4.66 versus ending
the turn. Entering Zone 3 gained 9.89 versus turning back but reduced escape
by 10.1 percentage points on paired runs.

**Monster entrance seal and escape target.** The monster advances on a
shared end-of-turn die roll. After Zone 3 and 2 ejections, its final advance
seals the sole entrance and kills everyone underground. Killed players lose
their carried treasure and bank zero. Only escapees compete on banked
treasure. Ties share first and all-dead or all-stranded games have no winner.
Map Lab screens editable numbers of layouts with two matched retreat policies.

Screened 80 layouts at the original boss pace, then tested 120 combinations
of finalists and monster timing. The available 75% test setup uses gates
in columns 5, 1, and 5, a monster spawn on turn 11, and advancement on
3+. A fresh seed of 20291190 with 4,000 players per policy produced 76.2%
escape for energy-aware retreat with one turn of slack and 56.175% escape
for fixed retreat on turn 14. Boss fatalities were 23.8% and 37.45%.
Banked treasure averaged 13.11875 versus 12.47975 per starting player and
17.2162 versus 22.2158 per escapee. The comparison is a test setup, not a
change to the default timing.
58 simulator tests passed, including all-dead games, shared boss rolls,
permanent closure, survivor scoring and generated maps. Godot 4.7.2 passed
the version check and import stopped on macOS certificate and settings errors.

**Route decisions.** Map Lab compares exact farm detours, fixed versus
energy-aware retreat, and availability of one item on the same layout.
Diagnostics report first gate crossings, time spent farming or shopping,
energy waits by action, and unextracted players by final zone. Equipment
trials report direct walking energy savings and run-level outcomes.
At seed 20261117 with 1,000 players per condition, Compact spine's Zone 1
farm banked 23.28, 24.04, 23.20 and 23.01 loot at detours of 0, 2, 4
and 6 steps. On Original snake, energy-aware retreat banked 25.20 versus
24.07 for fixed-turn retreat, and increased voluntary escape from 99.5%
to 100%. Disabling Flashlight reduced Zone 3 reach from 84.2% to 62.6%.
The browser reproduced all three comparisons. All 56 simulator tests
passed. Godot import stopped on macOS certificate and editor settings errors.

**Map Lab.** The localhost simulator accepts editable gate columns, farms,
shops and rock tiles on the 6×10 board. Its text view previews shortest
distances and animates actual action logs. A custom layout drives movement,
encounter locations, purchases, retreat, knockdown exits and boss ejections.
Map Lab and replay draw a continuous wall with one tile-wide opening at each
boundary. Replay seals the opening when either neighboring zone collapses.
Crossing tests cover all six selectable columns at all three boundaries in
both directions. The browser verified one opening per wall in both views and
that moving a gate moves the sole opening.
Simulation jobs keep their layout snapshot, including during a target search.
The browser rejected a blocked gate and verified a 21-step Rock switchbacks
return route. In a matched 4,000-player comparison on seed 20261117, the
Original snake and Compact spine required 24 and 9 return steps from the
deepest farm. Mean walking energy changed from 39.9 to 26.8, Zone 3 reach
from 84.7% to 97.4%, and banked loot from 23.88 to 23.29 per player.
51 simulator tests passed. The Godot pinned-version check passed before
import stopped on macOS system certificate and editor settings errors.

**Equipment balance experiment.** Added mixed, price-aware shopping, gear
effect tracking and original/tuned price comparisons. The Trail Map now
stacks with Boots on ordinary retreat tiles. The Safety Harness also reduces
monster pushback by one zone. Both changes apply to the control and tuned runs.
Searched 153 price sets at 280 players per set and checked the selected prices
against the original prices on fresh seed 20271090, with 4,000 players each.
The gap in actual gear use fell from 61.0 to 33.1 percentage points, with
standard deviation falling from 19.3 to 10.7 points. Banked loot increased
from 18.51 to 19.09. Voluntary extraction fell from 95.1% to 90.3%, and Zone 3
reach fell from 64.0% to 51.4%. All ten items activated in both mixed runs.
The tuned prices are an opt-in comparison. Verified 47 Python tests and
JavaScript syntax. The Godot validator passed its pinned-version check and
stopped at import on macOS certificate access and editor settings permissions.

**Version 3 — equipment strategies and consumables.** Ten permanent gear
items, five encounter-found potions, four shopping priorities, editable slot
limits, and a zone-depth limit are available. The overview compares the two
latest experiments and reports ownership and potion finds and uses. The replay
records each find, charge spent, and remaining potion inventory. The target
finder includes prices, purchase switches, potion chance and voluntary escape.
All 44 web simulator tests passed, including item effects, atomic rejection,
one-use potion charges, separate discovery rolls, and shopping behavior for
shallow farmers. JavaScript syntax passed. Godot validation stopped during
import because of the existing macOS certificate and editor settings errors.

**Version 2 — equipment, repeatable farms and boss collapse.** The latest
localhost model removes the fixed step allowance. Players spend Energy on
adjacent movement through alternating column-0/5/0 gateways. A permanent
Flashlight removes darkness costs, Boots halve movement costs, and a Climbing
Kit removes deep rough-ground costs. Shops spend carried loot; three repeatable
farms draw two encounters per activation for 2 Energy by default. The farming
quota is an AI choice, not a walking cap. The deepest farm is 24 tile steps home.

The boss starts in Zone 3 on configurable turn 12, with a shared per-game d6
each turn's end. A configurable 4+ collapses its zone permanently and ejects
players to the preceding safe gateway. It then threatens Zone 2 and Zone 1.
Surface evacuation after a Zone 1 ejection banks remaining loot after penalties;
graphs separate voluntary escape, forced evacuation, equipment spend, farm
activations, ownership and zone collapse. Replay marks shops, farms, gates,
inventory, boss dice and collapsed areas. The target finder includes new tuning
parameters and farming/ejection targets. Earlier v4/v1 numerical results below
are historical and do not describe this model.

Verification in this update: 35 Python tests passed, including energy-driven
multi-step turns, atomic rejections, two steps per Energy with Boots, both-way
equipment discounts, repeat farming and card counts, permanent blocked collapse
edges, shared boss rolls, ejection/evacuation, seeded replay, exact energy/loot
reconciliation, target search and localhost API jobs. JavaScript syntax passed.
Browser checks passed for a 4,000-player experiment, equipment/farm metrics,
map replay, and a late-retreat example with two boss ejections and all zones
closed. The new farming target search tested five quota settings and confirmed
a result within the requested one-activation tolerance using a fresh seed.
The narrow-screen search layout was corrected so min/max/step fields and
checkboxes remain usable. The browser reported no console errors.
The Godot validator was attempted again; its pinned-version check passed but
import encountered the previously recorded sandbox certificate/settings errors.
No Godot gameplay implementation was changed.

`outputs/local_web_simulator/` ports the v4 board model to a localhost web app,
served by Python's standard library without Tk or package dependencies. The UI
provides editable numbers/sliders, metric definitions and uncertainty intervals,
four overview graphs, board replay, CSV exports, and settings JSON save/load.
Target search varies 1–4 chosen integer parameters, tests the allowed grid or a
bounded seeded sample, and evaluates the five closest candidates with a fresh
seed. It reports unreachable targets and requires explicit Apply & run before
changing the experiment inputs. Per-player independent RNG streams allow
reproducible comparisons; per-player behavior matches v4 for identical streams.

Verification: 14 Python tests passed, including v4 parity, exact metrics,
movement/board areas, confidence-interval boundaries, reachable/unreachable
targets, bounded deterministic search and real localhost HTTP jobs. The v4's
13 regression tests and JavaScript syntax check also passed. Browser checks
covered initial 4,000-player calculation, target search and applying a candidate,
updated metrics and expedition replay. A requested 65% escape target found a
66.5% fresh-seed estimate (1,000 players); Apply & run measured 65.775% on 4,000
players with retreat turn 10 and energy gain 2. Tradeoffs are shown: Zone 3 reach
58.375%, average banked score 2.005, and more knockdowns than the original
settings. These are simulator estimates, not approved gameplay balance.

`sh tools/validate.sh` was retried: pinned Godot 4.7.2 passed, but import failed
on system certificate access and saving editor settings outside the sandbox.
No Godot gameplay code was changed and full Godot validation is not claimed.

`outputs/board_simulator_v4/` contains an updated copy of the user-supplied
`game_simulator_gui_v3.py`; the Downloads original is preserved. The standalone
Python model now tracks adjacent tile movement on a 6×10 open board, with six
Surface spaces and three 18-space cave zones. Retreat walks to the Surface,
paying energy and the step allowance for each tile. Position, visited-space
counts and remaining return steps appear in the log, CSV export and board view.
Zone turn thresholds allow movement rather than setting the position directly.
The README records the movement policy, experimental defaults and omissions.
These choices do not change the Godot expedition rules or milestone acceptance.

Verification: 13 Python behavioral tests passed, including a nine-step return,
late retreat failing to extract, final-turn extraction, tile discovery limits,
energy accounting and deterministic replay over 100 seeds. The modern local
Python/Tk runtime completed a 4,000-player GUI run. The system Tk 8.5 preview
became unresponsive and was stopped; the supplied Mac launcher prefers the
installed modern runtime and rejects Tk versions earlier than 8.6.
`sh tools/validate.sh` was attempted with Godot 4.7.2 but stopped during import:
system certificate access failed and editor settings could not be saved outside
the sandbox. The full Godot validation did not pass in this task. No Godot code
was changed.

## Implemented

- **Fresh expedition deals.** Restart keeps the current map and chooses a fresh deal seed. Generate reshuffles cave terrain by seed, keeping both entrances, the first approach, and the boss corridor fixed.

- **Expedition entrances.** The fixed 6×10 board is level below the grassy Surface shelf. Two stone cave entrances cross the 0.42-unit cliff edge. Prospector shops are at the deeper crossings.

- **Physical discovery tiles and decks.** Unexplored ruins have a marked tabletop stack. First entry flips the top card at the site and opens an illustrated Discovery reveal. Rewards slide from separate Treasure and Equipment decks before turning face-up. Monster and Nothing have their own Discovery faces. Explored tiles show a spent card. The finite Equipment deck is shared by discoveries and Prospector purchases.

- **Expedition cards and shops.** A parchment card flips when a character, Treasure, or Equipment card is drawn. The owner can open their private Treasure hand, while Equipment is available in a separate hand. Treasure values roll within configurable ranges. Each Prospector can sell one random unowned Equipment card in exchange for the lowest-value Treasure card. The expedition HUD uses warm stone and brass tones, and the compact seed controls start collapsed.

- **Fixed layout and collapse.** The solo playtest uses a 6×10 square board with seeded terrain and deals one seeded character card. A boss appears on round 10 and sweeps toward the Surface, destroying rows behind it. Extract or defeat the boss before the end of round 15. Boss victory awards a hoard and ends the solo run. The layout, character perks, and boss values live in `expedition_rules.gd`.

- **Solo expedition.** The main scene starts an expedition on the Surface. Energy starts at 4, increases by 2 each later round, and carries forward to a cap of 12. A bottom-right dial tracks the balance. Ruins draw one card on first entry. The HUD displays equipment, reveals the owner's treasure hand on request, and enables extraction after a cave visit and Surface return. The playtest uses movement costs of 1 in light and 2 in dark; the Flashlight reduces dark movement to 1.

- **Prospector’s Gateways.** Standard depth maps use generator v11. Mountains and quarries are paused. Each zone boundary has one free crossing marked by a timber shop and low stone walls. Gateway tiles stay clear of Remnant sites. Trading is deferred.

- **Rectangular square boards.** The sandbox starts with a 9×9 board of square tiles. Width and Length accept positive integers for either tile shape, with a combined limit of 1,024 tiles. Square movement uses four shared edges and hex movement uses six. Length runs from surface to deep cave. Hex mode also offers the original presets.

- **Selectable surface-to-cave board.** The World Seed panel offers 19, 37, 61, 91, and 127 tiles, with 127 as the default. Generator v9 slopes the board from an open surface edge toward the deep cave. The slope shares vertices across tile boundaries. Surface trees and fields give way to mushrooms, moss, and crystals. The inspector identifies the selected tile as Surface, Entrance Zone, Twilight Zone, or Deep Zone. Surface is a one-row grassy starting shelf. Founding is limited to that shelf, with a short vertical rock face and hop animation at the entrance edge. Each band uses a distinct ground palette. The existing Remnant count setting is independent of board size.

- **M0 — Foundation.** Godot 4.7.2 pin, project instructions, versioned design baseline, and local validator.
- **Phase 1 — Generate and Explore a 3D Hex Map.** The solo sandbox retains the radius-six board, seed controls, and camera controls including Q/E yaw and the animated O toggle.
- **Phase 2 — Regional Generation and Continuous 3D Terrain.** Generator v7 retains the 127 coordinate-based IDs. The proposed limits are 8–14 mountain tiles in two compact ranges, 6–10 lake tiles in two lakes, and eight quarry tiles across three sites. Mountain summits and quarry floors form continuous level connections across neighboring tiles and same-terrain corners. Mountains retain flat summits with decorative trees or houses, and quarry sites retain benches around their outer walls. The HUD reports counts and center elevation.
- Ground meshes, Jolt picking, and interpolated heights use the same triangles. Scenery and outlines follow the surface. Thin, muted hex borders mark every territory, with brighter hover and double selection outlines. The allocation bounds are **PROPOSED** preview tuning.

- **Phase 3 — First Civilization, Movement and Turns.** Found the blue civilization on a qualifying start, then control one two-unit army through 15 rounds with two actions per round. Adjacent movement claims territory. An articulated captain leads the army. Soldiers turn and march between hexes and hop over quarry walls. Founding centers a closer play view on the settlement, and Home or Reset View restores the full 127-tile overview. Ownership borders and settlement scenery reflect the session snapshot. Active run resets ask for confirmation.

- **Phase 4 — Buildings and the Resource Economy.** Round 1 opens with 3 Food, 3 Materials, and 2 Knowledge after the settlement payout. Farms, orchard facilities, quarry works, and research posts produce from the next round. Grow Population and Recruit use the same two actions as movement and construction, with a three-unit army cap. The HUD shows reserves, income sources, availability explanations, and a final economy summary. Numerical settings are **PROPOSED** prototype defaults. A grand-strategy command bar groups turn status and treasury above the board. A caret in the world-seed panel collapses the generation controls. Clicking a tile opens a floating details card that follows the tile as the camera moves. Found Settlement is a single bottom-center button that turns gold when a valid tile is selected. Contextual actions and End Turn sit in translucent cards along the bottom. The production summary stays on the right.

- **Cave camera.** The sandbox opens the standard seeded 127-hex map. The strategy camera orbits inside a faceted chamber with ceiling-hung stalactites, floor-grown stalagmites, and a rough rocky floor. Nearby formations fade as they obstruct the board. Plus, equals, minus, and the keypad ease between zoom steps over 220 ms. The scroll wheel controls zoom directly. The v8 cavern-region prototype is opt-in. The standard map uses permanent cave scenery across all seven terrain types: moss beds, mushroom orchards, amethyst quarries, survey beacons, weathered ruins, limestone spires, and underground pools.

- **Defensive Remnants.** The solo cave defaults to two outposts and one stronghold. The scene’s `remnant_civilization_count` previews two to six civilizations, with one outpost per civilization and one stronghold per complete pair. Select the army and click an adjacent amber attack marker to fight. Captures grant territory and keep the site model. Quarry and research builds use a small crew house. Multiplayer turns, scaling the board itself, neutral raids, and automatic site income are future work.

## Verification

- **Discovery and decks.** The full validator and windowed expedition test passed on Godot 4.7.2. Tests cover a first-entry draw from a marked ruin, the physical stack changing to a spent card, the Discovery-to-Treasure reveal sequence, no repeat draw, seeded replay, and shared Equipment stock running out without duplicates.

- **Card presentation and shops.** The full validator and windowed expedition checks passed. Tests cover the character flip, private Treasure, seeded values, rejected purchases preserving the draw state, and successful gateway purchases.

- **Fixed board and boss.** The full validator and windowed expedition test passed. Coverage includes terrain stability across seeds, character replay, the round-10 spawn, removed rows, the round-15 loss without extraction, and treasure on boss defeat.

- **Solo expedition.** The full validator and the windowed HUD test passed. The expedition suite checks starting Energy, carryover and cap, deterministic card order, one draw per ruin, privacy, the Flashlight discount, and extraction via the HUD.

- **Prospector’s Gateways.** The full validator and windowed sandbox checks passed. Tests verify terrain exclusions, one legal crossing at each boundary, rejected off-gateway moves, and model cleanup on regeneration.

- **Starting shelf.** The full validator verifies the height difference at the starting edge, continuous seams elsewhere, and surface-only founding. The windowed sandbox check passed and rendered the exposed rock face.

- **Custom dimensions.** The full validator and windowed test passed for typed square and hex dimensions, picking, and rejection of oversized input. Headless generation also completed for 32×32 and 1×1,024 in both shapes.

- **Square boards.** The full validator passed, including rectangular size limits, shared seams, center heights, and edge adjacency. The windowed sandbox test verified width and length entry on a 5×8 board and tile picking.

- **Remnants.** The full validator passed. The new suite checks site counts for two through six civilizations across 24 seeds, seeded combat replay, atomic rejection, capture without income, static garrisons, and the sandbox attack marker and dice feedback. The Remnant suite also passed in a 1152×720 Godot window.

- **Headless.** `sh tools/validate.sh` passed on `4.7.2.stable.official.ed1daf0bf`. It verified 101 seeds including the maximum seed, bounded counts, compact mountain cores, distinct lake and quarry groups, quarry profiles, exact surface replay, joined edge and corner elevations and level paths from tile centers to joins, mountain footprint and summit geometry, triangle winding and area, and height interpolation. Integration verified Jolt hit heights and tile IDs, unobstructed picks in both views, grounded scenery, draped outlines, invalid seed handling, repeated replacement, HUD focus, and camera controls. The solo suites passed placement and region tie-breaking, atomic rejection, deterministic replay, action exhaustion, quarry entry and exit, interrupted hops, canceled and confirmed resets, and completion after Round 15. Economy suites verified all four producers, exactly-once income through Round 15, mixed actions, affordability and cap checks, snapshot isolation, replay, grounded meshes, and resets.
- **Windowed.** Reviewed the overview, mountain ranges, lake shorelines, quarry terraces, and selection at 1152×720 and 1920×1080. Continuous mountain plateaus and shared quarry floors are visible while the hex outlines continue to mark territory boundaries. Phase 3 captures at both resolutions showed orchard prop clearance, the settlement and army together, legal destinations, a hop into a quarry, ownership, and the completion summary. Phase 4 windowed runs at both resolutions covered the opening payout, Grow + Recruit, a three-unit quarry hop, construction, next-round income, settlement footprints, and final reserves. The updated HUD was checked in opening, active, and finished states at both resolutions. Framing checks keep projected terrain below the command bar. Tile-card placement, dismissal, the seed-panel caret, bottom action-card placement and input, and gameplay were checked at both desktop sizes. The closer founding view, ordinary march, and Home overview were verified at both sizes. The headless economy suite also checks the captain’s quarry animation and standing pose after landing.
- **Performance.** On this Apple M5 at 1920×1080 with Compatibility rendering, four regenerations took 116–120 ms synchronously and 252–256 ms through the first rendered frame. A five-second orbit measured 120.2 engine FPS average, 8.13 ms median, and 10.73 ms p95 frame interval.

- **Current cave camera validation.** Windowed checks at 1152×720 and 1920×1080 covered orbit, zoom, and tile picking on the standard map. The keyboard zoom checks cover intermediate camera positions, rapid presses, the minimum distance, and cancellation with Home. The integration test checks that changing the seed changes the terrain while the surrounding chamber remains present.
- **Previous v8 prototype validation.** `sh tools/validate.sh` passed on Godot `4.7.2.stable.official.ed1daf0bf`. The cave sweep checked 101 seeds including the maximum, deterministic topology and surfaces, both routes at each boundary, entrance-only founding, reachability to the depths, and the fallback in all six orientations. A blocked move preserved the full session snapshot. Windowed Compatibility rendering on Apple M5 checked a full orbit at overview and close zoom at 1152×720 and 1920×1080, keyboard zoom and Home, picking through the shell, and animated movement over a bridge and a wall ledge. The cave run used a windowed host with a viewport rendered at each target size.

## Next

Phase 5 adds research. Full-match work still includes multiple civilizations, production timing, and versioned save/load. M1–M6 remain open under their original match-level acceptance criteria.
