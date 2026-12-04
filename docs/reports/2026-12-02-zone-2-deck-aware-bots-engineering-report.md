# Age of Collapse engineering handoff — deck-aware mining bots

## 1. Executive overview

On November 22, 2026, the user asked for the playable game rules, then reported that bots rarely or never mined Zone 2 even when its Treasure cards were much more valuable. The Godot bot had fixed seat-based depth preferences and did not consult deck odds when choosing a site. After the diagnosis, the user requested probability-based routing and explicitly extended the change to the Python simulator.

The chat implemented deck-aware mining in Godot and the regular Python Dice simulation, preserved Python's explicitly assigned depth runs, and changed Godot Balance to show actual card draws by zone. Historical matched runs demonstrated that both engines increased Zone 2 activity when valuable Treasure was common and reduced it when equally valuable Treasure was rare. The change was implemented and tested locally. No build or deployment was performed by this chat. Later project work added bot personalities and bounded lookahead, so the original measurements describe the November 22 policy.

## 2. Scope and source coverage

- Source Codex chat **List game rules**, ID `01a206a9-2e91-7192-b96d-573796c953d0`. The three completed engineering turns occurred from 10:28 to 10:53 p.m. Central on November 22, 2026. The handoff was requested December 2, 2026.
- Reviewed the visible conversation, the pasted handoff instructions, and the source chat through Codex's history reader. The reader listed four turns including the present request and returned no older-turn or item cursors. Some archived command outputs are bounded previews. No additional transcript material beyond the available record is assumed, and the original temporary evidence files were unavailable in the current checkout environment.
- Cross-checked the report against current GoDot and Python source, regression tests, repository state, and the project documentation. The source history establishes the November 22 change. The current files also contain later work whose individual edits cannot be attributed from this checkout's Git history.

## 3. Requirements and constraints

| Category | Requirement or decision |
| --- | --- |
| Explicit request | Explain the current game rules, diagnose the Zone 2 behavior, and make bots choose using deck probabilities. |
| Explicit scope correction | “python sim too” included the localhost Python Dice simulator as well as the Godot game. |
| Implementation decisions made in this chat | Use configured starting deck composition and expected card values. Weight the payoff by costs, combat exposure, and ability to return. Show actual draws by zone in Godot Balance. Retain explicitly fixed Python depth studies. |
| Project constraints | The versioned GDD governs the rules. Simulation owns state and randomness. Bots select legal commands using their observations. Preserve seeded replay and the engine pin. |
| Unapproved extensions | Counting the exact remaining card mix, forcing more equal traffic across zones, tuning the default rules or map for that outcome, and distributing new builds would be separate decisions. |
| Handoff request | Save one Markdown report. This reporting turn made no application or other documentation changes. |

The first answer described the November 22 playable Dice Expedition preset, including the 1–5 seat setup, Energy-based movement, finite shared decks, combat and knockdowns, shops and items, Surface banking, and the Round 12–15 boss and scoring window. It was a rules explanation. Current rules should be taken from the [GDD](../GDD.md) and applicable playtest configuration, particularly where later combat and map revisions supersede that answer.

## 4. Work completed

### Godot

- In [`DiceExpeditionBot.choose()` and `_select_site()`](../../game/ai/dice_expedition_bot.gd), replaced the depth assignment with a comparison of eligible sites. Previously all bots aimed shallow for the first three rounds and then followed a seat-index preference. In a five-seat game, seats 2 and 5 preferred Zone 2 if controlled by bots. Mining the tile underfoot and early gold banking could still divert them.
- The initial forecast multiplied each zone's Treasure fraction by mean Treasure value, added a discounted expected Monster bounty, and multiplied by the site's available draw count. It discounted the result for mining Energy, round-trip travel, and estimated Monster counterattacks, taking Sword and Shield into account. It rejected forecast trips that exceeded the return budget or entered a threatened zone. The bot compared sites before deciding whether to mine underfoot. Banking and retreat remained explicit policy decisions, with the initial deeper banking thresholds adjusted to avoid immediate return after a valuable early draw.
- [`DiceExpeditionStudy._accumulate()`](../../game/ai/dice_expedition_study.gd) recorded `cards_by_zone` from the number of cards removed from each deck. [`_show_report()`](../../game/presentation/dice_expedition_setup.gd) replaced the Shallow/Middle/Deep seat-cohort rows with preset-versus-tuned per-zone draws per game. Surface qualification, score, collapse, and aggregate draw metrics remained available.

### Python

- [`engine.shared_game()`](../../outputs/local_web_simulator/engine.py) routed ordinary Dice runs through the existing strategy-study planner in [`adaptive_route.py`](../../outputs/local_web_simulator/adaptive_route.py). Explicit `depths` still invoke `dice_rules.automated_choice()`. Earlier shared-deck modes retain their separate policy path.
- `pick_plan()` respected scheduled retreat, occupancy, personal and shared site limits, exhausted decks, configured depth and opening-round limits, and outbound and return Energy. The payoff used `deck_composition()` and `mean_treasure()`, including configured exact-value profiles, plus estimated bounty and risk. The late-match high-value preference was also weighted by Treasure probability.
- [`dice_rules.choose_pick()`](../../outputs/local_web_simulator/dice_rules.py) became the shared Pickaxe choice helper for regular adaptive and explicit fixed-depth Dice bots. [`balance_study.py`](../../outputs/local_web_simulator/balance_study.py) adopted the updated adaptive action interface and refreshed cached plans after relevant actions. Explicit fixed-route controls remained available for comparison.

## 5. Architecture and interfaces

Godot uses `DiceExpeditionMatch` as the authority for the board, decks, timing, and commands. The policy reads the public snapshot, current settings, available sites, legal actions, and its own private observation. Callers submit `{actor, revision, action}` and read a `CommandResult`. Rejected commands preserve state and RNG. The forecast uses configured composition and public deck size. A pending legal Pickaxe choice exposes the permitted card choices to that seat.

Python's `AgentMatch` owns the model and journal. The batch runner enumerates the acting seat's legal actions and commits the policy's selection via the existing internal commit path. Adaptive planning inspects deck lengths and settings to forecast draws. Combat and card selection resolve through the existing Dice machinery. The change introduced no dependency or save-schema migration. Replay of accepted commands and new bot decisions are different reproducibility concerns. An older journal can replay its accepted moves, while an updated policy can choose different future moves from the restored state.

## 6. Decisions and alternatives

- **Configured probabilities.** A 30-gold card should attract fewer trips if it is the only Treasure card in the deck. The forecast therefore weights payout by its draw probability and compares routes against a return budget. This is an estimate based on starting odds, with the remaining count used to cap draws and skip exhausted decks.
- **Adaptive default with fixed experimental controls.** Reusing Python's strategy-study policy brought the ordinary simulator onto the adaptive path while preserving controlled route comparisons. The engines share an approach and use their own seed series and policy details.
- **Observed activity in Balance.** Counting cards drawn directly answers whether a zone was used. A seat's label described a preference and could not answer that question. Draw counts measure card volume, with a farm potentially yielding two cards from one activation.

## 7. Verification and evidence

### November 22 implementation checks

Eight matched five-seat games per setting on the default board produced the following totals. Each engine used its own seed series. These are observed draws across the sampled games.

| Zone 2 settings | Godot draws | Python draws |
| --- | ---: | ---: |
| Preset | 145 | 68 |
| 24 Treasure cards worth 30 gold each | 240 | 203 |
| 1 Treasure card worth 30 gold | 36 | 19 |

- The final historical `sh tools/validate.sh` succeeded on Godot `4.7.2.stable.official.ed1daf0bf`, including Dice rules, the screen integration suite, and setup and bots. The first restricted run hit macOS certificate and editor-setting access errors. A subsequent run reached a two-round UI test whose bot activity assertion failed under the conservative return budget. The fixture was given 6 starting Energy so it continued to test real bot actions and human handoff, then the full validator passed.
- The final historical `python3 -m unittest discover -s outputs/local_web_simulator` passed all 130 tests. The first sandboxed run could not bind a temporary loopback server for the HTTP tests. The rerun with loopback access passed.
- The native and Python regressions cover common versus rare high-value Treasure on matched games. Python also asserts that `max_zone=1` prevents Zone 2 draws. Godot's screen test checks the completed Balance report and the handoff.

### December 2 handoff checks

- Independently inspected both current policy entry points, the Godot draw aggregation and report, the retained regression tests, and worktree metadata.
- Reran the current Python `StrategyStudyTests.test_default_simulation_mines_where_deck_odds_pay_off`. It passed in 0.349 seconds. The current full suites, Godot runtime, live site, and disk image contents were outside this verification pass. The historical numerical totals are corroborated by the source chat's tool outputs and the [status entry](../STATUS.md).

## 8. Current state and delivery

- The work is present in the local sources. The December 2 checkout is on an unborn `main` branch with an empty index for these files and no configured Git remote. No commit in this checkout can be cited for the change. This says nothing about Git history that may exist in another checkout.
- The current code still uses configured deck odds and actual per-zone draw reporting. It also includes later personalities, seeded choice variation, and one-to-four-turn route forecasts. Later rules include opposed combat and seeded site layouts. These are recorded in [Architecture](../ARCHITECTURE.md), [Decisions](../DECISIONS.md), and [Status](../STATUS.md).
- The November 22 work was delivered as source. A running Python server needs a restart to load new modules. Existing macOS Balance Lab images are separate artifacts with unverified source provenance for this chat. Project Status records a December 1 web deployment attributed to other work. The handoff did not inspect the running build or tie it to this chat's source state.

## 9. Known issues and remaining work

No open defect was established for the original Zone 2 request. The policy can still prefer another zone when travel, combat, congestion, closing time, gear, or rules make it more attractive. The results are a bounded regression and provide no evidence of general balance or optimal play. Configured starting probabilities do not account for the exact composition remaining after individual draws. If games appear unchanged, identify the actual entry point, preset, and build before modifying the planner.

## 10. Engineer continuation guide

1. Identify the running variant and capture the map, seed, configured Treasure counts and ranges, and bot lineup. In Python, confirm whether the caller uses regular Dice mode or passes explicit depths. In Godot, use **Setup & Balance** with the same board and seats across comparisons.
2. Run the targeted tests below from the repository root. The Godot validator needs the pinned engine. The full Python suite also needs temporary loopback binding.

   ```sh
   sh tools/validate.sh
   (cd outputs/local_web_simulator && python3 -m unittest test_balance_study.StrategyStudyTests.test_default_simulation_mines_where_deck_odds_pay_off)
   python3 -m unittest discover -s outputs/local_web_simulator
   ```

3. Compare the preset with Zone 2 at 30 gold per Treasure, first using the preset treasure count and then using one Treasure card. Check that the rich/common variant draws more from Zone 2 than both controls, that completed matches remain legal, and that Python's explicit depth and maximum-depth controls work. Count draws by zone rather than seat assignment. Later builds can produce different totals with the same directional result.
4. If the user requests a release, verify the target separately. The [Python README](../../outputs/local_web_simulator/README.md) covers launching the local server and packaging the macOS app. Treat packaging and deployment as distinct from a passing source test.

## 11. Evidence index

| Evidence | Location |
| --- | --- |
| Project requirements and milestones | [GDD](../GDD.md), [Implementation plan](../IMPLEMENTATION_PLAN.md) |
| Command, save, and bot boundaries | [Architecture](../ARCHITECTURE.md), [Decision record](../DECISIONS.md) |
| Historical measurement and later work | [Status](../STATUS.md), entry “Dice Expedition deck-aware bots — November 22, 2026” |
| Godot regressions | [Setup and bots](../../tests/test_dice_expedition_setup.gd), [Screen integration](../../tests/test_dice_expedition_screen.gd), [Validator](../../tools/validate.sh) |
| Python regression and reproduction preset | [Strategy study tests](../../outputs/local_web_simulator/test_balance_study.py), [five-seat no-cache preset](../../outputs/local_web_simulator/playtests/deep_upside_no_cache.json) |
| November 22 temporary evidence | `/tmp/aoc-deck-bots-godot.log`, `/tmp/aoc-deck-bots-python.log`, `/tmp/aoc-deck-bot-comparison.gd`, and `/tmp/aoc-deck-bot-comparison.log` were absent during this handoff. The source chat retains output excerpts and final command results. |
