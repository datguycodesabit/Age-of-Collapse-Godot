# Age of Collapse Testing and Evaluation Appendix

Prepared December 3, 2026. Supports the [three report sections](2026-12-03-testing-and-evaluation.md). Gold values are means unless stated otherwise; pp means percentage points. Historical studies and new results remain separate.

## Appendix A Design questions and historical versions

The following source chats were opened through the chat-history reader. Relevant user requests and final responses are preserved in [chat evidence](../../outputs/engineering_testing_20261203/chat_evidence.json). A chat records the reason for a test; it does not independently reproduce its numerical result.

| Source chat | Question or design decision recovered |
| --- | --- |
| Build Excel game simulator | Model the 6 × 10 board and the full walk home; add editable text maps and one crossing per boundary; encourage deeper exploration; test equipment strategies, prices, empty encounters, and a roughly 75% escape experiment. |
| Design player combat and boss advance | Make collapse depend on round number plus a die, so retreat must use probabilities. Request high-attack, high-HP, and balanced monsters. Specify approximate 20%/50%/75% Striker wins for no gear/Sword/Shield; implementation used two Energy after mining as its checkpoint. |
| Port Python simulator to Godot | Port the selected five-seat rules, then implement solo play, feedback, and setup/balance comparisons on matched maps and seeds. |
| Align Godot engine with Python sim | Make the port playable and expose mining, banking, and return requirements. |
| Collect report evidence | Prior report evidence packet focuses on board-game variables and distinguishes simulation from physical construction. This chat was reviewed separately; the preserved excerpt file above contains the four design/implementation chats. |

The current project checkout has no Git commits. A separate retained Balance Lab checkout supplied two actual historical versions, inspected read-only:

| Commit | Date | Role |
| --- | --- | --- |
| `9cab54764c398dbc3d04ae544013ec7440547342` | November 22, 2026 | Initial committed Balance Lab snapshot. |
| `2bbfecb4c34f921151152142540993717bdf865b` | November 24, 2026 | Rolled monster combat and boss playtest; 26 files changed, 1,375 insertions and 95 deletions. The rolled preset specified 32 boss HP and a 55% challenge threshold. |

The separate checkout is `/Users/carmelodalio/Documents/ChatGPT/Age of Collapse Balance Lab`. [Commit metadata](../../outputs/engineering_testing_20261203/version_history.txt) records the inspected versions. Earlier Tk code remains in `outputs/board_simulator_v4/`; its 13 tests were rerun. Historical versions were inspected, not rerun as complete old releases. The new sequential-combat condition changes only the resolver switch in the current code; it is not a reconstruction of the entire November 24 build.

Historical numerical sources:

- [STATUS](../STATUS.md): named sections “Standalone balance simulator,” “Dice deck balance,” “Site placement and deep cache,” “Opening Energy and farm placement,” “First shop purchase study,” “Round limits and action timing,” “Rolled enemy combat,” and “Opposed combat and Docker website.”
- [Earlier physical-game evidence packet](2026-12-02-engineering-report-evidence-packet.md): ten historical studies with before/after tables and source qualifications.
- [Combat report](2026-12-02-combat-boss-mac-release-engineering-report.md) and [deck-aware policy report](2026-12-02-zone-2-deck-aware-bots-engineering-report.md): calibration and policy-method details.
- [Blind agent-match notes](../../outputs/local_web_simulator/playtests/blind_five_player_20261122_notes.md): seed 2026112201, five AI seats. Coordinator notes count 282 actions; the retained journal includes 286 commands with its opening/resume segment. Winner banked 16 gold; no human participants are established by this record.

These sample counts must not be added into a claimed total of independent final-design games. Several searches reused seeds, some reported players rather than games, and rules changed between stages.

## Appendix B December study procedure

The [experiment script](../../outputs/engineering_testing_20261203/run_study.py), [frozen manifest](../../outputs/engineering_testing_20261203/manifest.json), [execution log](../../outputs/engineering_testing_20261203/run.log), and [per-game JSONL](../../outputs/engineering_testing_20261203/games.jsonl) preserve the experiment. The manifest includes all resolved settings, both boards, route-policy parameters, Python version, and SHA-256 hashes of the simulator modules and experiment script.

Reproduce from the project root:

```sh
PYTHONDONTWRITEBYTECODE=1 python3 outputs/engineering_testing_20261203/run_study.py
```

This command regenerates the manifest, raw game records, CSV, and summary in the output directory. Preserve the supplied evidence files before running it against later code.

| Design element | Specification |
| --- | --- |
| Experimental configurations | Eight, including the control; 600 games each. |
| Lineups | Lone shallow: depths 1/2/2/3/3. Rotating competition: depths 1/2/3 plus two cyclic extra depths. |
| Seat rotation | Lone lineup rotates every game; rotating lineup rotates after each three-game depth-allocation cycle. |
| Seed blocks | 20261203 and 30261203; 150 games per block per lineup. |
| Seed formula | `(block + game_index × 15485863) modulo 2^53`. Game index is 0–149 within each block. |
| Randomization units | 300 distinct seed values reused across eight configurations and two lineups. |
| Match length | Up to 15 rounds, five seats, 60 tiles, three 50-card decks. |
| Movement and sites | One Energy per Move, up to two squares or four with Boots; mines one Energy/card; farms two Energy/two cards in control. |
| Boss | Arrival Round 12; HP 32; hoard 35; faces 1/1/2/4/7/9; minimum estimated challenge probability 40%. |
| Control recipe | Exact equivalent of the server’s opposed-combat preset, resolved into all Settings fields. |
| Purchasing | Existing fixed-depth policies have gear purchasing disabled. Found equipment and consumables remain enabled. |
| Measured outcomes | Qualified score, split wins, route mining and subsequent banking, Surface finish, cards drawn, deck exhaustion, boss attempts/kills, command count, estimated time. |

Policies pursue assigned depths and react after each action. Shallow and middle policies use deposit thresholds 7/17/24 with a two-Energy return slack; the deep policy uses 5/13/19 with three-Energy slack. Their depth-specific threshold is applied, so the tested shallow threshold is seven and the deep threshold 19. They can use alternative regular mines. Duels and boss challenges remain legal and are considered by the combat policy. Changing a route assignment is not part of this fixed-policy experiment.

Each match uses separately seeded streams for seats, potion rolls, player combat, boss movement, boss combat, and duels. Zone decks are seeded, shuffled, shared, and non-refilling. Holding the seed fixed aligns random inputs where the same streams are consumed in the same way; different choices can change later stream consumption, deck allocation, and interactions. Matched seeds do not guarantee identical events after paths diverge. Python and Godot also need supplied identical inputs for strict command-by-command parity; matching an integer seed alone does not establish identical games across engines.

For route means within one lineup, the existing `balance_study.interval` method clusters seats by game. For paired effects, let `d(i)` be the mean of the two lineup-specific route-score differences at seed `i`. The reported estimate is `mean(d)` and its approximate 95% interval is `mean(d) ± 1.96 × sample_sd(d)/sqrt(300)`. Equal lineup weighting is intentional; it differs from pooling all player seats. Comparisons are exploratory, with no correction for multiple comparisons. Confidence intervals describe variability within this simulator and policy set, not model error or human behavior.

“Banked later” means a positive deposit after the first mining action at the assigned depth. That deposit may contain Treasure obtained elsewhere; the measure does not trace each card’s origin. It also does not require finishing on Surface. “Surface finish” is final scoring qualification; no boss was killed in this experiment, so all qualifying seats were on Surface. A split-win share is per seat: multiply by the number of route seats before comparing total shares in a fixed lineup.

Timing uses 15 seconds per turn start, three per movement step, five per mining action, five per drawn card, eight per combat exchange, five per bank, 12 per purchase, seven per item use, three per End Turn, 12 per boss roll, and 15 per collapse. These are assumptions in `tune_turn_length.Timing`, not stopwatch measurements. Software execution took approximately 69.9 seconds; that runtime is unrelated to predicted tabletop match duration.

## Appendix C Complete route results

Each lineup table contains 300 games per configuration. Intervals following mean score are approximate 95% intervals clustered by game. Players column counts seat outcomes, not independent games.

### Lone shallow lineup

| Configuration | Depth | Players | Score and 95% interval | Win share | Mined | Banked later | Surface |
| --- | ---: | ---: | --- | ---: | ---: | ---: | ---: |
| Opposed control | 1 | 300 | 26.71 [25.63, 27.79] | 64.50% | 100.0% | 100.0% | 98.7% |
| Opposed control | 2 | 600 | 15.48 [14.74, 16.22] | 16.31% | 100.0% | 83.8% | 99.7% |
| Opposed control | 3 | 600 | 9.01 [8.48, 9.54] | 1.44% | 100.0% | 76.7% | 99.5% |
| Start 2 | 1 | 300 | 24.47 [23.42, 25.53] | 61.11% | 100.0% | 100.0% | 98.3% |
| Start 2 | 2 | 600 | 13.86 [13.15, 14.57] | 16.50% | 100.0% | 81.2% | 99.5% |
| Start 2 | 3 | 600 | 8.79 [8.25, 9.33] | 2.94% | 100.0% | 73.7% | 99.7% |
| Refill 3 | 1 | 300 | 35.77 [34.19, 37.36] | 60.83% | 100.0% | 100.0% | 93.7% |
| Refill 3 | 2 | 600 | 22.99 [22.10, 23.88] | 19.08% | 100.0% | 93.8% | 98.0% |
| Refill 3 | 3 | 600 | 9.92 [9.39, 10.44] | 0.33% | 99.3% | 82.0% | 99.3% |
| No Tonic | 1 | 300 | 26.66 [25.59, 27.74] | 67.67% | 100.0% | 100.0% | 98.7% |
| No Tonic | 2 | 600 | 15.09 [14.37, 15.81] | 14.44% | 100.0% | 82.3% | 99.7% |
| No Tonic | 3 | 600 | 8.51 [7.96, 9.06] | 1.72% | 100.0% | 70.8% | 99.0% |
| Cache 6 | 1 | 300 | 26.56 [25.51, 27.60] | 69.89% | 100.0% | 100.0% | 98.7% |
| Cache 6 | 2 | 600 | 14.63 [13.94, 15.32] | 15.06% | 100.0% | 82.2% | 99.2% |
| Cache 6 | 3 | 600 | 7.14 [6.89, 7.39] | 0.00% | 50.0% | 45.7% | 99.8% |
| Farm cost 3 | 1 | 300 | 19.12 [18.19, 20.04] | 42.25% | 100.0% | 99.0% | 98.7% |
| Farm cost 3 | 2 | 600 | 14.10 [13.44, 14.76] | 24.03% | 100.0% | 82.0% | 99.5% |
| Farm cost 3 | 3 | 600 | 9.17 [8.65, 9.69] | 4.85% | 100.0% | 77.7% | 99.7% |
| Sequential combat | 1 | 300 | 23.34 [22.03, 24.65] | 56.67% | 100.0% | 99.0% | 98.7% |
| Sequential combat | 2 | 600 | 9.81 [9.13, 10.50] | 18.33% | 99.0% | 53.5% | 99.2% |
| Sequential combat | 3 | 600 | 3.54 [2.97, 4.11] | 3.33% | 70.0% | 24.5% | 99.0% |
| Original sites | 1 | 300 | 21.33 [20.54, 22.12] | 52.33% | 100.0% | 99.7% | 100.0% |
| Original sites | 2 | 600 | 15.12 [14.45, 15.79] | 18.25% | 100.0% | 87.7% | 99.3% |
| Original sites | 3 | 600 | 10.48 [9.98, 10.98] | 5.58% | 100.0% | 85.5% | 99.7% |

### Rotating route counts

| Configuration | Depth | Players | Score and 95% interval | Win share | Mined | Banked later | Surface |
| --- | ---: | ---: | --- | ---: | ---: | ---: | ---: |
| Opposed control | 1 | 500 | 18.37 [17.53, 19.21] | 35.80% | 99.8% | 93.2% | 96.2% |
| Opposed control | 2 | 500 | 15.22 [14.38, 16.06] | 19.20% | 100.0% | 83.8% | 98.0% |
| Opposed control | 3 | 500 | 9.69 [9.04, 10.34] | 5.00% | 100.0% | 74.0% | 99.0% |
| Start 2 | 1 | 500 | 17.13 [16.31, 17.95] | 35.50% | 99.8% | 91.8% | 96.4% |
| Start 2 | 2 | 500 | 13.71 [12.90, 14.52] | 21.20% | 100.0% | 78.0% | 97.4% |
| Start 2 | 3 | 500 | 8.09 [7.44, 8.74] | 3.30% | 100.0% | 64.4% | 99.4% |
| Refill 3 | 1 | 500 | 22.95 [21.76, 24.13] | 39.20% | 96.6% | 85.8% | 92.4% |
| Refill 3 | 2 | 500 | 20.92 [19.84, 22.01] | 18.90% | 100.0% | 88.4% | 94.0% |
| Refill 3 | 3 | 500 | 11.13 [10.51, 11.75] | 1.90% | 100.0% | 87.4% | 99.6% |
| No Tonic | 1 | 500 | 18.27 [17.44, 19.09] | 37.80% | 100.0% | 93.4% | 96.4% |
| No Tonic | 2 | 500 | 14.98 [14.18, 15.78] | 18.10% | 100.0% | 83.4% | 98.2% |
| No Tonic | 3 | 500 | 7.83 [7.15, 8.51] | 4.10% | 100.0% | 58.8% | 98.8% |
| Cache 6 | 1 | 500 | 18.41 [17.60, 19.23] | 39.80% | 100.0% | 93.8% | 96.0% |
| Cache 6 | 2 | 500 | 14.53 [13.74, 15.32] | 19.70% | 100.0% | 82.6% | 97.8% |
| Cache 6 | 3 | 500 | 6.79 [6.52, 7.06] | 0.50% | 40.0% | 35.8% | 99.6% |
| Farm cost 3 | 1 | 500 | 13.92 [13.22, 14.62] | 24.30% | 99.6% | 91.2% | 98.0% |
| Farm cost 3 | 2 | 500 | 13.88 [13.14, 14.62] | 27.57% | 100.0% | 82.8% | 98.0% |
| Farm cost 3 | 3 | 500 | 8.56 [7.92, 9.19] | 8.13% | 100.0% | 68.6% | 98.2% |
| Sequential combat | 1 | 500 | 11.54 [10.64, 12.44] | 24.47% | 100.0% | 68.0% | 98.0% |
| Sequential combat | 2 | 500 | 11.14 [10.34, 11.93] | 30.53% | 99.6% | 61.0% | 99.2% |
| Sequential combat | 3 | 500 | 4.13 [3.52, 4.74] | 5.00% | 58.4% | 27.8% | 98.6% |
| Original sites | 1 | 500 | 15.85 [15.17, 16.53] | 31.10% | 99.4% | 93.0% | 98.2% |
| Original sites | 2 | 500 | 14.99 [14.26, 15.72] | 20.80% | 100.0% | 85.6% | 98.8% |
| Original sites | 3 | 500 | 10.57 [9.96, 11.18] | 8.10% | 100.0% | 80.2% | 99.8% |

### Deck demand and qualification

| Configuration | Lineup | Zone 1 draws | Zone 2 draws | Zone 3 draws | Surface seats out of 1500 |
| --- | --- | ---: | ---: | ---: | ---: |
| Opposed control | Lone | 19.03 | 14.20 | 3.98 | 1491 |
| Opposed control | Rotating | 21.91 | 12.49 | 3.58 | 1466 |
| Start 2 | Lone | 17.57 | 12.89 | 3.78 | 1490 |
| Start 2 | Rotating | 20.10 | 11.35 | 3.01 | 1466 |
| Refill 3 | Lone | 24.65 | 21.90 | 4.70 | 1465 |
| Refill 3 | Rotating | 25.89 | 18.02 | 4.28 | 1430 |
| No Tonic | Lone | 19.03 | 14.30 | 3.56 | 1488 |
| No Tonic | Rotating | 21.95 | 12.47 | 2.74 | 1467 |
| Cache 6 | Lone | 19.05 | 14.61 | 1.55 | 1490 |
| Cache 6 | Rotating | 21.96 | 12.69 | 1.03 | 1467 |
| Farm cost 3 | Lone | 13.89 | 12.67 | 3.93 | 1491 |
| Farm cost 3 | Rotating | 16.21 | 10.90 | 3.34 | 1471 |
| Sequential combat | Lone | 15.68 | 8.79 | 2.89 | 1485 |
| Sequential combat | Rotating | 13.14 | 8.94 | 2.17 | 1479 |
| Original sites | Lone | 15.02 | 14.61 | 4.01 | 1494 |
| Original sites | Rotating | 18.44 | 12.52 | 3.58 | 1484 |

Every deck-depletion count was zero. Every boss-attempt and boss-kill count was zero. These outcomes apply to the fixed-depth policies and cannot establish that the adaptive game is free of deck shortages or boss challenges. Machine-readable [route CSV](../../outputs/engineering_testing_20261203/routes.csv) and [complete summary](../../outputs/engineering_testing_20261203/summary.json) include additional outcomes and block-level means.

## Appendix D Paired effects and combat odds

Effects below are candidate minus opposed control, in gold, with 95% intervals. Each estimate averages the two lineup-specific route means equally within each of 300 matched seeds.

| Configuration | Zone 1 effect | Zone 2 effect | Zone 3 effect |
| --- | --- | --- | --- |
| Start 2 | -1.76 [-2.07, -1.45] | -1.62 [-1.98, -1.26] | -1.13 [-1.49, -0.77] |
| Refill 3 | +7.22 [+6.21, +8.23] | +6.54 [+5.77, +7.31] | +1.34 [+0.76, +1.92] |
| No Tonic | -0.07 [-0.28, +0.15] | -0.31 [-0.63, -0.00] | -1.33 [-1.79, -0.88] |
| Cache 6 | -0.06 [-0.24, +0.12] | -0.78 [-1.07, -0.48] | -2.50 [-2.98, -2.02] |
| Farm cost 3 | -6.22 [-6.82, -5.62] | -1.40 [-1.92, -0.88] | -0.65 [-1.10, -0.20] |
| Sequential combat | -4.80 [-5.76, -3.84] | -4.68 [-5.46, -3.91] | -5.64 [-6.22, -5.06] |
| Original sites | -4.10 [-4.69, -3.52] | -0.39 [-0.88, +0.09] | +1.21 [+0.83, +1.59] |

### Exact Striker victory probabilities at two Energy

Sword and Shield are upgraded to the zone’s level; no Grenade or Bow is applied. Both gear means equipping Sword and Shield together. Values enumerate die outcomes through the resolver rather than sampling fights.

| Resolver | Zone | No gear | Sword | Shield | Both gear |
| --- | ---: | ---: | ---: | ---: | ---: |
| Sequential | 1 | 19.44% | 54.63% | 74.87% | 88.43% |
| Sequential | 2 | 17.66% | 55.56% | 70.85% | 88.89% |
| Sequential | 3 | 15.22% | 55.56% | 69.72% | 88.89% |
| Opposed | 1 | 61.88% | 99.64% | 75.05% | 99.64% |
| Opposed | 2 | 28.63% | 92.57% | 42.69% | 98.58% |
| Opposed | 3 | 12.41% | 85.42% | 23.59% | 96.70% |

The [full exact-odds file](../../outputs/engineering_testing_20261203/exact_combat_odds.json) contains two resolvers × three zones × three monster profiles × five Energy levels = 90 scenario rows, each with four loadout probabilities, for 360 probabilities. These were not counted as simulated games.

### Cache diagnostic

At seed 20261203 in the lone-shallow lineup, zero-based seat 3 reached the deep farm in Round 4 with one Energy and collected six cache gold. It subsequently drew no Zone 3 cards and banked six. Without the cache, the same assigned seat drew two farm cards in Round 5, was knocked down, later drew a nine-gold card at a regular deep mine, and banked nine. The [diagnostic traces](../../outputs/engineering_testing_20261203/cache_diagnostic.json) preserve the two deep seats in both runs. Source inspection of `tune_treasure.choose` shows the mechanism: mining is allowed when the hand is empty or estimated risk is low. Giving the bot gold changes that branch. This example supports the policy-interaction explanation, not a universal causal explanation for every lost score point.

The control deep route also varied across blocks: its lone-lineup mean was 8.28 on the first block and 9.74 on the second. Shallow means were 26.03 and 27.40. In the rotating lineup, shallow means were 17.39 and 19.35 versus deep means 8.95 and 10.43. The shallow lead persisted, while the differences demonstrate why one seed block should not be treated as an exact balance value.

## Appendix E Verification and reproduction

| Check | Observed result | Evidence |
| --- | --- | --- |
| Study accounting | 4,800 unique configuration/lineup/block/game records, five seats each, 300 distinct seed values; 873,162 commands. | Raw JSONL and summary. |
| Deterministic reproduction | Eight sampled game executions reproduced route records exactly: control/cache/start-two/sequential, each in both lineups at seed 20261203. | [Reproduction results](../../outputs/engineering_testing_20261203/reproduction_checks.json). |
| Additional diagnostics | Two executions at the same seed collected cache/no-cache traces. | Cache diagnostic JSON. |
| Python simulator | 157 tests passed. | [Successful test log](../../outputs/engineering_testing_20261203/python_tests_full_access.log). |
| Retained board simulator | 13 tests passed. | [Legacy log](../../outputs/engineering_testing_20261203/legacy_tests.log). |
| Godot engine | Pinned 4.7.2; all 22 named validator checks passed, followed by two Python packaging tests. | [Successful validator log](../../outputs/engineering_testing_20261203/godot_validation_full_access.log). |
| Exact probability calculations | 90 scenario rows, four loadout probabilities each. | Exact-odds JSON. |

The 4,800-game experimental count excludes eight deterministic audit executions, two diagnostic reruns, and games internal to regression suites. It also excludes all historical runs. The first restricted Python invocation failed because an HTTP test could not bind localhost; the restricted Godot invocation failed on macOS certificate/editor-settings access. Both passed with the access needed for those checks. The original failed logs are retained beside the successful logs. No public service or deployment was changed.

Historical cross-engine evidence is distinct from these reruns: eight games/1,526 commands matched when supplied identical random inputs during the initial port; a later opposed-combat check compared 180 exact-odds cases and reported a maximum discrepancy below one millionth. Those historical parity checks were not repeated by this report.

## Appendix F Design changes and evidence

| Evidence chain | Historical response | Remaining evaluation |
| --- | --- | --- |
| Deck holdout: means 18.84/10.97/6.99 became 13.49/16.57/11.15. | Selected the narrower route-score spread for that rule version. | New opposed-combat results require a new balance baseline. |
| Start-four confirmation: deep later banking 57→64% and 52→63%. | Start four, refill two retained. | Current study supports a positive score effect; no human pacing measurement. |
| Site study: selected no-cache means 19.39/19.11/11.38; six-cache deep mean 15.08. | Selected A3/F5/F10 farm arrangement and no cache. | New original-site comparison changes several positions, so it does not isolate one farm. |
| Off-lane shallow farm: lone farmer split-win share 1.7%. | Rejected that alternative. | Test milder shallow adjustments instead of assuming complete suppression is desirable. |
| Legacy attack/Tonic experiment: 8.51/8.81/8.86/9.20 banked treasure for old/lower attack/Tonic/both. | Added deep recovery and reduced the earlier attack value. | Opposed enemy faces now need their own calibration. |
| First shop trial: shallow no-buy 18.15, opening Shield 15.17, Sword 14.41, Boots 13.85. | Explored lower prices, field buying, and later gold payments. | Current fixed routes do not measure optimized shopping. |
| Boss calibration: 63/1,000 Python kills and 54/1,000 native kills. | Adopted the calibrated sequential rolled preset at that stage. | Opposed fights and current adaptive boss policies need fresh checks. |
| Current study: shallow lead, Sword/Shield reversal, cache policy interaction. | No default rule change made during report preparation. | Test alternatives on fresh seeds, then compare with human decisions before selecting revisions. |

For the physical prototype, these changes correspond to moving site markers, revising printed Treasure values/counts, changing Energy and shop references, and replacing enemy HP/attack tables. The available records establish simulated and software revisions; physical fabrication and human playtesting require their own observations. Human validation should record player count, prior experience, teaching time, match duration, rules questions, route choices, gear purchases, boss attempts, and final qualification/score under a declared rule version.
