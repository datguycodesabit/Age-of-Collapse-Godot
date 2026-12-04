# Age of Collapse — software and project-history evidence appendix

Archived broad collection, December 2, 2026. The [revised primary packet](2026-12-02-engineering-report-evidence-packet.md) focuses on physical game design and balancing variables. This appendix preserves earlier software, deployment and full-history evidence.

This packet collects material for the supplied grading sheet. It is a source collection, not a finished submission or a new gameplay specification. The grading sheet determines the organization; instructions quoted within historical documents are evidence of past work, not new instructions to carry out. No application code, rules, service, or deployment was changed to prepare this packet.

## How to use the evidence

Use the section corresponding to each grading criterion, select the strongest relevant evidence, and cite the linked source. Explain what a measurement means and its limits rather than copying numbers alone. Early civilization mechanics, intermediate expedition experiments, Python presets, and current Godot rules describe different versions. They must not be merged into one supposed final ruleset.

| Label | Meaning in this packet |
| --- | --- |
| **RETAINED** | An artifact is present and was inspected during this collection. Artifact presence does not by itself reproduce an old test result. |
| **HISTORICAL** | A result is reported in STATUS or an existing engineering handoff. The original experiment was not rerun for this packet. |
| **INSPECTED** | Current documentation, configuration, or test/source text was inspected. This establishes what is written or implemented, not that execution passes today. |
| **DERIVED** | Arithmetic calculated from the cited recorded values; no new experiment. |
| **PROPOSED** | A recommendation, untested target, or missing-evidence collection activity. |

Historical handoffs summarize source chats and have their own coverage limits. This collection reviewed the files available in this workspace; it did not independently retrieve every original chat. The current checkout has no commits and no tracked files, so a Git-based reconstruction of its development is unavailable. No current gameplay test suite, live website probe, or new balance study was run here.

### Source key

| ID | Source | Best use |
| --- | --- | --- |
| S01 | [Game Design Document](../GDD.md) | Confirmed concept requirements, current Godot rules, historical proposals and requirement traceability. |
| S02 | [Technical architecture](../ARCHITECTURE.md) | Simulation ownership, command boundaries, determinism, save versions, online projections and rendering. |
| S03 | [Implementation plan](../IMPLEMENTATION_PLAN.md) | Milestone acceptance criteria; these are not proof of completion. |
| S04 | [Project status](../STATUS.md) | Historical studies, validation, visual reviews, performance and deployment records. Cite the relevant heading. |
| S05 | [Decision record](../DECISIONS.md) | Rationale for engine choice, simulation separation, bots, combat, generated maps and networking. Two entries use D007; cite their titles as well as their number. |
| S06 | [Foundation and phase-planning handoff](2026-12-02-foundation-and-phase-planning-engineering-report.md) | Original design requirements and early implementation/planning boundaries. |
| S07 | [Combat, boss and Mac release handoff](2026-12-02-combat-boss-mac-release-engineering-report.md) | Historical combat calibration, 1,000-game studies and installer provenance. |
| S08 | [Deck-aware bots handoff](2026-12-02-zone-2-deck-aware-bots-engineering-report.md) | Matched reward-probability comparisons and verification limitations. |
| S09 | [Board usability and generated maps handoff](2026-12-02-dice-expedition-board-usability-engineering-report.md) | Input, Draw interaction, bounded generation and 100-seed checks. |
| S10 | [Presentation handoff](2026-12-02-dice-expedition-presentation-engineering-report.md) | Cave clearance, action-bar iteration and visible die-face arithmetic. |
| S11 | [Controls and risk-removal handoff](2026-12-02-replace-random-risk-prompts-engineering-report.md) | User-requested simplification and the stale browser-package defect. |
| S12 | [MacBook Docker hosting handoff](2026-12-02-macbook-docker-hosting-engineering-report.md) | Hosting alternatives, configuration checks and unresolved runtime availability. |
| S13 | [Blind five-seat playtest notes](../../outputs/local_web_simulator/playtests/blind_five_player_20261122_notes.md) | One AI-agent match, per-seat results, observations and hypotheses. |
| S14 | [Archived design history](../reference/design-history.txt) | Supplied interview fragment and retrospective synthesis; not complete original interview answers. |
| S15 | [Tabletop playtest rules draft](../PLAYTEST_RULES.md) | Physical materials, fixed board and historical sequential combat; combat conflicts with the current opposed-roll GDD. |

## 1. Summary — 10 points

### 1.1 Introduction — 2 points

**Report-ready facts:** Age of Collapse began as a turn-based civilization survival concept. Players would expand resource territories, research technologies, contest neutral sites and prepare for a warned catastrophe. The intended digital treatment used readable 3D miniatures and dice-driven outcomes. The active prototype later became Dice Expedition: prospectors spend Energy to explore a cave, draw from finite zone decks, acquire equipment, bank gold and escape collapse or defeat a boss. [S01, S06]

The original concept targeted 2–4 civilizations, a 60-minute match and a teaching/onboarding ceiling of 15 minutes. These are **untested concept targets**, not measured achievements. Current local setup supports 1–5 seats; the approved online mode supports 2–5 humans. Different modes must retain their own player-count claims. [S01]

**Engineering problem to explain:** create a playable, understandable risk-and-reward loop while preserving deterministic rules, valid state transitions, private information and reproducible testing. The project records support analysis of route incentives, equipment costs, boss participation, interface clarity and performance. They do not establish compliance with course requirements that were not supplied.

### 1.2 Summary of work done — 4 points

| Work area | Evidence available | Qualification |
| --- | --- | --- |
| Design definition | Confirmed/proposed requirement separation, technical decisions, phased acceptance criteria. [S01–S06] | Early numerical rules were proposals. |
| Early 3D prototype | Seeded hex maps, continuous terrain, camera/picking, two-action movement, ownership and production. [S04, S06] | Retained civilization sandbox is separate from current expedition gameplay. |
| Expedition rules | Energy economy, shared finite decks, equipment, banking, combat, collapse and scoring. [S01, S02] | Several historical rule versions coexist. |
| Experimental tooling | Python balance simulator, matched route studies, configurable maps/rules and study exports. [S04, S08] | Automated policies represent tested strategies, not all human play. |
| Bots and replay | Deck-aware decisions, personalities, bounded lookahead and versioned command journals. [S02, S04, S08] | Python and Godot use different RNGs and save formats. |
| Presentation | Original procedural miniatures, board-side card draws, contextual actions, equipment UI and staged combat. [S09, S10, S04] | Visual inspection is distinct from human usability testing. |
| Delivery | Historical Mac Balance Lab installer, Godot Web packaging and private authoritative online rooms. [S07, S12, S04] | Current public availability was not tested for this collection. |

### 1.3 Summary of results — 4 points

Useful headline results, each expanded later:

- **HISTORICAL:** eight matched games per setting produced Godot Zone 2 draw totals of 145 for the preset, 240 for abundant high-value Treasure and 36 for rare high-value Treasure. Python totals were 68, 203 and 19. This supports responsiveness to configured expected rewards. [S08 §7]
- **HISTORICAL:** separately calibrated sequential rolled-combat studies recorded boss kills in 63/1,000 Python games and 54/1,000 Godot games. These met the historical 5–8% target under those policies; they do not measure current opposed combat. [S07 §7]
- **HISTORICAL:** generated-board checks covered 100 seeds from −50 through 49 and reported 100 distinct valid layouts with preserved gate and nearby-farm constraints. [S09 §7]
- **HISTORICAL:** staged and public network acceptance suites completed two- and five-player matches, with reconnect, rejection, privacy and final-state consistency checks. [S04, “Public online multiplayer release” and December 1 release entries]
- **HISTORICAL / DERIVED:** the recorded WASM transfer fell from 39,514,754 to 10,054,758 bytes, a 74.55% reduction. Reduced rendering work did not demonstrate an improved frame interval. [S04, “Faster browser loading and lower presentation work”]

## 2. Preliminary Design — 20 points

### 2.1 Summary of preliminary design process — 5 points

| Stage | Development recorded | Evidence and boundary |
| --- | --- | --- |
| Supplied design history; foundation November 11 | Interview material was separated into confirmed requirements and testable proposals. Godot 4.7.2, typed GDScript and independent simulation were selected. | S06; S05 D001–D005. Only Q16–19 and a retrospective synthesis are available from the original interview. |
| Early world-generation phases | Map-only sandbox, then continuous terrain, camera inspection and seeded regeneration. A 19-tile plan preceded an observed 127-tile implementation. | S06 §§3–4. Exact dates and authorization for every intervening change are unavailable. |
| Civilization gameplay phases | Settlement placement, two-action movement, ownership, 15-round completion, then buildings, population, recruitment and next-round production. | S03; S04 “Implemented” and “Verification.” These do not establish completion of all M1–M6 match criteria. |
| Earlier solo cave expedition | Surface-to-depth board, character/discovery/equipment decks, Energy movement and a row-by-row boss threat. | S01 “Earlier solo expedition prototype”; S02. This mode used different Energy and boss rules. |
| November 18–21 Python lab | Equipment/farming/zone-collapse experiments, command-driven agents and shared decks. | Dated S04 entries; S05 D006. No claim that each later choice resulted from a controlled experiment. |
| November 22 Dice Expedition | AI-agent playtest, deck/route/equipment/Energy studies, whole-Energy movement, native Godot port and deck-aware bots. | S04, S08, S13. Multiple changes occurred on the same date; do not infer an exact order beyond explicit source statements. |
| November 24–25 | Duels, boss calibration, rolled enemy attacks, native personalities, Treasure parity and adjustable planning. | S07; S04 dated studies. The installer is a historical Python snapshot. |
| November 26 | Opposed combat appears in later records; interface simplification, cache correction, board-side draws, generated sites, cave clearance and die readability were developed. | S04; S09–S11. Preserve each source’s scope rather than attributing everything to one chat. |
| November 30–December 1 | Private online rooms, equipment/combat presentation, synchronization and rendering/loading optimization. | S04; S02 online and rendering sections. Recorded deployments are historical observations. |

**Design alternatives worth discussing:** map-first visible prototypes versus simulation-first sequencing; shared mechanics versus faction-exclusive rules; continuous terrain versus stepped terraces; per-zone shared card stacks versus one stack at every site; fixed layouts versus bounded seeded generation; fixed counters versus sequential rolled attacks versus opposed rolls; native-only delivery versus a separate Python laboratory and Web build. [S05–S11]

### 2.2 Description of preliminary design — 5 points

The original civilization proposal used Food, Materials and Knowledge; settlements, armies and production sites; Economy, Military and Science research; era advancement; neutral Remnants; long seasons; early objectives; and a revealed final catastrophe. Each player had two actions plus automatic production. Factions shared the same systems and could have distinct bonuses. The proposed 15-round structure was preserved during prototyping. [S01 confirmed requirements and proposed rules; S06]

| Preliminary proposal or implemented sandbox setting | Recorded value | Status |
| --- | --- | --- |
| Initial match test map | Radius-two axial hex grid, 19 tiles | Proposal for initial match tests; not the current expedition board. |
| Later terrain sandbox | Radius-six hex grid, 127 tiles | Historically implemented preview. |
| Terrain generator v7 | 8–14 mountains in two ranges, 6–10 lakes in two lakes, eight quarry tiles in three sites | Proposed tuning, tested structural bounds. |
| Founding reserves | 2 Food, 2 Materials, 1 Knowledge | Sandbox rule. |
| Round 1 balances after capital payout | 3 Food, 3 Materials, 2 Knowledge | Historically verified economy behavior. |
| Producer construction | 2 Materials and one action; yield begins next round | Sandbox rule, not current Energy-based expedition economy. |
| Growth / recruitment | 2 Food / 2 Materials and one action | Sandbox rule; army cap three. |
| Neutral era schedule | Rounds 1–5, 6–10 and 11–15 | Full-concept proposal, not proof of active neutral events. |
| Season change | Start of Round 8 in the proposed two-season mode | Full-concept proposal. |
| Catastrophe warning | Start of Round 12; four remaining player turns including Round 12 | Full-concept timing proposal. |

Sources: S01, S03, S04 “Implemented” / “Verification,” S06. The early prototype’s defender-wins-ties battle rule differs from current opposed combat, where ties cause no damage.

### 2.3 How the design meets requirements — 7 points

The table below maps **project concept requirements**, not independently verified instructor requirements. The original rating synthesis listed 13 high-rated ideas; individual original scores and the full assignment specification are absent. [S01 “High-rated requirement traceability”; S14]

| Requirement | Evidence of design response | What remains unproven or different |
| --- | --- | --- |
| Physical pieces | Digital pawns, miniatures, buildings and board sites; tabletop inventory/draft. | Digital representation does not establish a manufactured physical prototype. |
| Different group sizes | Current local 1–5 seat settings and online 2–5 human rooms. | Original 2–4 civilization scaling and fairness are separate criteria. |
| Dice | Committed d6 combat, visible rolled faces, enemy lookup tables. | Physical dice use and human comprehension were not measured here. |
| Clear effect cards | Card reveals, exact costs, contextual actions and six-face combat reference cards. | Visual QA is available; novice comprehension data is missing. |
| High-risk attacks | Boss challenges, duels and risk of losing carried gold. | Original optional Material attack commitment is a different mechanic. |
| Delayed effects | Collapse threat beginning Round 12, increasing advance likelihood. | Original catastrophe-deck survival conditions are not fulfilled by this alone. |
| Multiple victory paths | Banking and escape; defeating the boss ends play and affects eligibility. | Highest remaining banked gold still determines current ranking. Original science/territory/economy objectives are separate. |
| Volatile final turn | Late banking decisions, public leader responses and collapse risk. | Evidence includes one AI-agent match; perceived fairness needs humans. |
| Event/effect tiles | Mines, farms, shops, gates and earlier ruins/outposts. | Original neutral world-event system is not established as complete. |
| Easy setup | Quick starts, seed preview, generated/custom boards and host configuration. | No recorded novice setup-time success rate. |
| Random disasters | Seeded collapse rolls in the expedition. | This differs from the proposed civilization catastrophe deck. |
| Consistent actions | All callers submit legal commands to authoritative simulation. | Shared faction research and full civilization progression remain separate scope. |
| Movement obstacles | Gates, occupancy, closed zones and earlier impassable terrain. | Seasonal pass blocking remains an original concept proposal. |

Sources: S01–S05; S09–S10; S13. Describe conceptual continuity honestly; do not use similar themes to claim every original milestone is complete.

### 2.4 Preliminary game rules — 3 points

For the earliest design, summarize the civilization proposal above and clearly label its proposed values. For the first expedition rules, explain that the solo mode used 4 starting Energy, +2 each later round, a cap of 12, discoveries on first entry, a Round 10 boss and a Round 15 deadline. Later Dice Expedition replaced first-entry rewards with paid mining, finite zone decks and repeat banking. [S01]

An additional **historical tabletop draft** is retained in S15. It has a fixed 6×10 board, 4 starting Energy, a cap of 10, shared 50-card decks and player-first sequential combat. Its closing statement calls it current, but its combat instructions conflict with the active opposed-roll GDD. Cite it as a draft, not as final current rules. The original civilization proposal also contains a physical component inventory; neither document proves those components were built.

## 3. Testing & Evaluation — 30 points

### 3.1 Description of all testing performed — 10 points

This is an inventory of testing documented in the inspected records, not a claim that every historical run is independently recoverable. Most original temporary logs are unavailable. Repeated suite passes at different stages overlap; never add their test counts to obtain a total number of distinct tests.

| Test family | Procedure / scenarios represented | Evidence / result classification |
| --- | --- | --- |
| Engine/import/startup | Check pinned version, import project, run headless startup; validate explicit success markers and reject engine/script errors. | HISTORICAL passes in S04/S06; current [validator](../../tools/validate.sh) INSPECTED. |
| Terrain generation | Seed sweeps, valid allocations, stable topology, shared seams, heights, winding, picking and regeneration. | HISTORICAL: 100-seed early checks; later 101 seeds including maximum seed. [Map suite](../../tests/test_map.gd), [cave suite](../../tests/test_cave_map.gd). |
| Civilization rules/economy | Valid starts, legal/illegal movement, two-action exhaustion, atomic rejection, one payout per round, delayed building income, affordability, caps, resets and replay. | HISTORICAL S04 “Verification”; [session suite](../../tests/test_game_session.gd), [economy suite](../../tests/test_economy.gd). |
| Neutral sites | Counts for 2–6 civilization settings across 24 seeds; replay, rejection, capture and static garrisons. | HISTORICAL S04; [Remnant suite](../../tests/test_remnants.gd). Does not prove later neutral event-card behavior. |
| Dice simulation | Deal composition, movement, round transitions, mining, items, combat, duels, boss scoring, save/restore and backward compatibility. | Current [Dice suite](../../tests/test_dice_expedition.gd) INSPECTED; historical full passes in S04/S07–S09. |
| Illegal-action safety | Wrong actor/revision, unaffordable or otherwise unavailable actions preserve resources, revision, decks and RNG. | S02, S04, S07; source suites retained. |
| Probability calculation | Enumerate outcomes using the resolver’s damage tables; inspect exact single-fight odds and configured profiles. | HISTORICAL S07; [enemy combat](../../game/simulation/dice_enemy_combat.gd), [Python profiles](../../outputs/local_web_simulator/enemy_profiles.py). |
| AI-agent playtest | One five-seat, 15-round match using gpt-6.2-sol at low reasoning; independent seat decisions, private observations and debriefs. | RETAINED notes and 286-command journal; not a human study. S13. |
| Automated balance experiments | Fixed/adaptive policies, matched seeds, rotating seats/route counts, screening and fresh-seed confirmation. | HISTORICAL S04/S07/S08. Policy and rule versions materially affect results. |
| Bot decision regressions | Abundant/rare rewards, route choice, return budgets, personalities, legal commands and deterministic continuation. | [Strategy study tests](../../outputs/local_web_simulator/test_balance_study.py), [native setup/bot suite](../../tests/test_dice_expedition_setup.gd). INSPECTED; historical passes. |
| UI integration | Dialog focus and guards, camera access, click-to-command behavior, Draw/stack parity, handoff privacy, interrupted draws and Skip parity. | S09–S11; [screen suite](../../tests/test_dice_expedition_screen.gd). HISTORICAL. |
| Visual review | Windowed captures at 800×600, 1152×720, 1280×720 and/or 1920×1080 depending on feature; containment, clearance and readable combat. | HISTORICAL S04/S09/S10. Not every feature was tested at every size. Nonuniform-image checks detect blank output, not correctness by themselves. |
| Save/replay | Regenerate/replay accepted commands, compare continuation and remaining RNG/decks; preserve old resolvers. | S02/S04/S07; retained AI journal exists, but was not replayed for this packet. |
| Online rooms / transport | Recipient privacy, unauthorized/stale rejection, resume, complete 2-/5-player matches, identical final public states and omitted server secrets. | HISTORICAL S04; [room suite](../../tests/test_online_rooms.gd), [transport acceptance](../../tests/test_online_transport.gd). |
| Online playback | Queued manual encounters, spectator catch-up, JSON projection conversion, double clicks, acknowledgments, rejection recovery and timeouts. | HISTORICAL December 1 S04; [online combat](../../tests/test_online_combat.gd). |
| Performance / packaging | Native draw calls/frame intervals, browser transfers/caching/main-thread samples, gzip byte equivalence and asset hash invalidation. | HISTORICAL S04; [render suite](../../tests/test_render_work.gd), [package tests](../../tests/test_web_package.py). |
| Installer / hosting | Historical DMG mount/signature/architecture/smoke checks; Compose parsing; attempted runtime/host availability checks. | S07/S12. Checksum freshly matched; original smoke checks not rerun. |

### 3.2 Presentation and discussion of results — 12 points

#### A. One blind AI-agent match: behavior and usability hypotheses

**RETAINED:** [Decision notes](../../outputs/local_web_simulator/playtests/blind_five_player_20261122_notes.md) and [replay JSON](../../outputs/local_web_simulator/playtests/blind_five_player_20261122.json). Seed 2026112201, five seats, up to 15 rounds. Notes identify 282 accepted actions during the coordinator run; the retained journal has **286 commands including the opening/resume segment**, confirmed by parsing its JSON. All player seats were AI agents, not human participants.

| Seat | First bank | Deepest zone mined | Recorded finish | Banked gold |
| --- | --- | --- | --- | ---: |
| 0 | No positive bank | Zone 1 | Surface; zero-gold outcome described as not qualified with gold in the notes | 0 |
| 1 | Round 7 | Zone 1 | Escaped; winner | 16 |
| 2 | Round 2 | Zone 1 | Underground at deadline | 7 |
| 3 | Round 5 | Zone 1 | Underground at deadline | 7 |
| 4 | Round 14 | Zone 1 | Escaped | 12 |

Seat 0 reached Zone 2 but did not mine there. Four of five seats discovered short shallow loops; no seat bought gear, and none mined Zones 2 or 3. Two independently identified the shallow farm as efficient. The winner reacted to the public leader’s late score and banked an additional six gold on the final farm trip. [S13]

**Interpretation:** the match motivated hypotheses about shallow farming, visibility of deep rewards, purchase incentives and return budgeting. One seed cannot establish a dominant strategy. Banked gold alone did not imply scoring eligibility: two seats with seven banked gold remained underground. A later timing or price change cannot be credited to this match without an explicit source connection.

#### B. Deck and route incentives

**HISTORICAL:** S04 “Dice deck balance,” 100-game holdout starting seed 7091221 after screening six configurations over 60 games each. Five-seat policies rotated one shallow farmer, two Zone 2 seats and two Zone 3 seats. Map, Energy, boss and prices were held fixed. Scores counted underground finishes as zero.

| Assigned route | Previous mean score | Selected mean score | Change (DERIVED) | Selected Surface finish |
| --- | ---: | ---: | ---: | ---: |
| Zone 1 farm/bank | 18.84 | 13.49 | −5.35 | 90% |
| Zone 2 | 10.97 | 16.57 | +5.60 | 98.5% |
| Zone 3 | 6.99 | 11.15 | +4.16 | 97.5% |

The spread of route means decreased from 11.85 to 5.42 gold (**DERIVED**). This is evidence of a narrower payoff spread among these fixed policies, not equal strategic value or voluntary deep exploration.

**HISTORICAL:** S08 “November 22 implementation checks,” eight matched five-seat games per setting on the default board. Each engine used its own seed series. Values below are total Zone 2 cards drawn across the games, not per-seat means or win rates.

| Zone 2 setting | Godot draws | Python draws |
| --- | ---: | ---: |
| Preset | 145 | 68 |
| 24 Treasure cards, each worth 30 gold | 240 | 203 |
| One Treasure card worth 30 gold | 36 | 19 |

The richer common reward attracted more draws; a rare high-value reward attracted fewer. The planner therefore responded to probability as well as maximum payout. Engine totals should not be treated as a cross-language equality test. The handoff also records a focused Python regression passing in 0.349 seconds on December 2; this packet did not rerun it. [S08]

**HISTORICAL:** later Treasure tuning used 150 matched five-seat games per preset from seed 20281125. Mean card draws per game were: [S04 “Python Dice Expedition treasure balance”]

| Preset | Zone 1 before → after | Zone 2 before → after | Zone 3 before → after |
| --- | ---: | ---: | ---: |
| Default Dice | 0.07 → 19.48 | 7.01 → 8.47 | 15.61 → 13.31 |
| Rolled combat | 0.00 → 2.93 | 4.63 → 4.01 | 5.30 → 4.89 |

The revised Zone 1 deck used 15 Treasure cards worth 4–5; Zone 2 used 23 worth 3–6. Zone 3 retained 28 worth 8–12. The follow-up parity study reports different totals after additional policy/native changes; do not substitute its numbers into this before/after table. Activity distribution is not the same metric as scoring balance.

#### C. Equipment: costs and tradeoffs

**HISTORICAL:** S04 “First shop purchase study,” 200 five-seat games per route/policy across two seed blocks, matched seeds and rotated tested seat against four fixed no-purchase routes. Table entries are mean scores under historical card-count prices.

| Route | No purchase | Opening Shield | Opening Sword | Opening Boots |
| --- | ---: | ---: | ---: | ---: |
| Zone 1 | 18.15 | 15.17 | 14.41 | 13.85 |
| Zone 2 | 19.42 | 17.24 | 15.65 | 17.52 |
| Zone 3 | 9.82 | 2.87 | 2.87 | 9.50 |

Opening Shield/Sword trips reduced the share of Zone 3 seats that actually mined there to 28.5%, versus 100% for the no-purchase route. An opportunistic shallow Shield reduced knockdowns from 0.305 to 0.150 per match, while mean score was 16.50 versus the 18.15 no-buy reference. Safer did not necessarily mean a higher score.

A separate 180-game matched comparison found two-card Zone 3 Boots scored 14.88 versus 12.98 without gear. The estimated paired gain was 1.90 gold with an approximate 95% margin of ±1.96. Because that interval includes zero, do not claim a clearly established positive effect from that comparison alone. A later 160-game confirmation reported a 2.18-gold Boots gain with margin ±2.34, also spanning zero. [S04 “First shop purchase study” and “Equipment tuning”]

Later gold-value payments and lower prices are separate revisions. Current prices cannot be assigned to the historical table. A same-day strategy dashboard study recorded a different Zone 3 Boots policy gain of 6.12 ±2.37; policy/configuration differences prevent pooling these estimates. [S04 “Gold-value shop payments” and “Strategy balance dashboard”]

#### D. Starting Energy, site placement and duration

**HISTORICAL:** S04 “Opening Energy and farm placement,” fresh confirmation of 120 matched games per policy and lineup.

| Fixed-route lineup | Starting Energy | Zone 1 mean | Zone 2 mean | Zone 3 mean | Zone 3 banked after mining |
| --- | ---: | ---: | ---: | ---: | ---: |
| One shallow farmer | 2 | 17.22 | 18.10 | 11.36 | 57% |
| One shallow farmer | 4 | 18.88 | 19.49 | 12.80 | 64% |
| Rotating route counts | 2 | 12.35 | 17.08 | 10.82 | 52% |
| Rotating route counts | 4 | 13.29 | 18.46 | 12.82 | 63% |

Across adaptive lineups, Zone 3 mining increased from about 50% to 56% of seats. An off-lane shallow farm with three starting Energy reduced the lone farmer’s split-win share to 1.7% in the holdout, and that site move was rejected. The selected preset increased starting Energy to four while keeping refill at two. [S04]

**HISTORICAL model estimates, not stopwatch measurements:** S04 “Round limits and action timing,” 100 games per seed block at seeds 8358127 and 27419381. Configured planning/action seconds excluded setup and teaching.

| Setting | Estimated match time | Other recorded outcome |
| --- | --- | --- |
| 15 rounds | 40.6–40.7 minutes | Mean player turn 31.5–31.6 seconds; p95 55–57 seconds; Zone 3 Surface finish 95%. |
| 14 rounds with tighter deep-return buffer | 37.9–38.1 minutes | Zone 3 Surface finish 91.5–92.5%; more than round count changed. |
| 16 / 18 rounds | About 43 / 47 minutes | Same boss schedule in the recorded sensitivity study. |

The source recommended 15 rounds and a flexible 60-second player pacing target. These estimates do not verify a 60-minute human match or a 15-minute teaching target.

#### E. Boss calibration and combat

**HISTORICAL:** S07 §7; studies used the older fixed-counter or sequential rolled-counter rules, before current opposed combat.

| Experiment | Sample / seed information | Recorded outcome |
| --- | --- | --- |
| Initial fixed-counter integration | 100 matched five-seat games; seed 20261124 | 875 duels, zero boss attempts, 99.0% Surface finishes. |
| Earlier/weaker boss stress case | Reported with the initial comparison | 25 attempts, 24 kills; the narrative reports more collapse deaths. Do not invent an unreported death count. |
| Python calibration grid | Nine HP/threshold combinations, 400 matched games each | 3,600 candidate-game runs **DERIVED**, not 3,600 independent validation seeds. |
| Python fresh validation | 1,000 five-seat games; start seed 20271124 | 84 challenges, 63 kills: 6.3% of games. Surface finishes 93.18%, versus 98.96% in the fixed-counter comparison. |
| Godot fresh validation | 1,000 five-seat games; start seed 20301124, stride 104729 | 103 challenges, 54 kills: 5.4% of games; 9,467 duels; 4,679/5,000 seats finished on Surface. |

The Godot Surface proportion is 93.58% (**DERIVED**). Python kills/challenges were 75.0%; Godot kills/challenges were 52.43% (**DERIVED**). These attempt-conditional percentages use a different denominator from the 6.3% and 5.4% per-game boss-kill rates. They do not directly measure an arbitrary player’s single-fight chance.

Both fresh studies met the historical 5–8% per-game goal. The whole-preset comparison included policy changes, so the lower Surface rate cannot be attributed solely to enemy dice. No current opposed-combat boss-kill rate is established by these old results.

#### F. Personalities and lookahead

**HISTORICAL:** S04 “Native Dice Expedition bot personalities,” paired 1,000-game five-bot policies on the default map; seed 20401124, stride 104729. New styles rotated seats.

| Metric | Old policy | New personalities | Change (DERIVED) |
| --- | ---: | ---: | ---: |
| Scoring qualification | 95.3% | 93.4% | −1.9 percentage points |
| Mean banked gold/seat | 5.39 | 8.41 | +3.02 gold |
| Zone 3 reach | 56.7% | 85.5% | +28.8 percentage points |
| Duels | 9,428 | 3,750 | −5,678 |
| Boss challenges / wins | 92 / 49 | 119 / 65 | +27 / +16 |

| Style | Split-win share | Qualified | Mean banked gold | Zone 3 reach | Duels | Boss attempts |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Banker | 14.9% | 93.8% | 7.47 | 86.7% | 382 | 22 |
| Delver | 19.8% | 93.7% | 8.11 | 87.3% | 436 | 16 |
| Prospector | 18.8% | 93.8% | 8.38 | 81.8% | 472 | 11 |
| Duelist | 25.8% | 93.6% | 9.64 | 83.6% | 2,033 | 18 |
| Boss Hunter | 20.8% | 92.3% | 8.45 | 87.9% | 427 | 52 |

Ties split wins; rounded shares total 100.1%. These are strategy-style results under tested settings, not equal-strength proof. More gold and deep exploration came with slightly lower qualification.

Lookahead was also tested. Across 30 matched Python opening seeds, Zone 3 targets fell from 127/150 before lookahead to 55/150 on Standard, with 63 shallow and 32 middle targets. Thirty native complete matches per level produced first-mined zones of 86/37/27 seats on Standard and 60/40/50 on Expert. A 100-game mixed-depth run per Python preset did **not** show monotonically increasing head-to-head win rate with depth. Calling deeper search “stronger” requires further evidence. [S04 “Adjustable Dice Expedition bot lookahead”]

#### G. Generated maps and interaction

**HISTORICAL:** 100 seeds from −50 through 49 produced valid, reproducible and distinct layouts; all six permitted mine/farm count combinations appeared in each zone. Fixed gates, the Surface shop and nearby farms were preserved. Save/restore reproduced the resolved board, while fixed/generated matches with the same seed had equal initial decks and RNG states. Current corresponding assertions remain in the Dice rules suite. [S09 §7; INSPECTED test source]

The distribution is 2/3/4 mines with probabilities 50/35/15%, one/two farms with 75/25%, and one underground shop per zone. This bounds setup variation; it does not establish equal profitability or fairness across all seeds. Expected counts are 2.65 mines and 1.25 farms per zone (**DERIVED**), not observed sample averages. [S01, S09]

The board-side draw work recorded six inspected images at 1152×720 and 1920×1080, stack-click acceptance and 96-pixel Draw / 52-pixel playback bars. Later action-bar revisions changed these dimensions. The final seven-action wrapping fixture used two rows and a 153-pixel dock at 800×600; one row and 106 pixels at the wider tested sizes. Ten final cave/action-bar captures passed nonuniform-image checks. These are historical layout fixtures, not current dimensions. [S09 §7; S10 §7]

#### H. Rendering and loading

**HISTORICAL:** S04 “Rendering load and post-combat synchronization” and “Faster browser loading and lower presentation work.” Native measurements used Godot 4.7.2 Compatibility on Apple M5; do not compare these directly with the earlier 127-hex sandbox’s FPS.

| Native metric | Before | After | Interpretation |
| --- | ---: | ---: | --- |
| Board draw calls, first batching pass, 1280×720 | 1,459 | 949 | 34.96% reduction, DERIVED. |
| Waiting-combat draw calls, first pass | About 1,758 | About 1,026 | About 41.64% reduction, DERIVED. |
| Menu construction, later pass; one sample | 119.9 ms | 29.5 ms | 75.40% reduction, DERIVED; small sample. |
| Menu nodes | 2,015 | 758 | 62.38% fewer, DERIVED. |
| Board draw calls, later pass, 1280×720 | 949 | 690 | 27.29% reduction, DERIVED. |
| Waiting-combat calls, later pass, 1920×1080 | 1,009 | 750 | Separate measurement from first pass. |
| 1,000 stationary cave update calls | 244.7 ms | 0.42 ms | Cached stationary work; not whole-game speed. |
| Board p95 frame interval, later pass | 16.68 ms | 18.08 ms | Increased by 1.40 ms; no demonstrated improvement. |
| First real match construction, later samples | 74.3 ms | 83.6 ms | Increased; deferral removes disposable startup work, not the cost of a real board. |

The first pass also changed 4× MSAA to 2× and applied a 60 FPS cap; native p95 intervals near 11 ms uncapped versus 16.9 ms capped are not evidence of a CPU speedup. The later pass retained renderer, 2× MSAA and 60 FPS cap.

| Web metric | Before | After | Interpretation |
| --- | ---: | ---: | --- |
| Engine WASM transferred bytes | 39,514,754 | 10,054,758 | 74.55% reduction, DERIVED. |
| Engine JS bytes | 279,815 | 68,471 | 75.53% reduction, DERIVED. |
| Game package bytes | 634,808 | 550,511 | 13.28% reduction, DERIVED. |
| Fresh-profile localhost menu sample | 1,070 ms | 783 ms | 26.82% faster in this sample, DERIVED. |
| Repeat-navigation sample | 475 ms | 592 ms | Slower despite reduced asset requests. |
| Three-second waiting-board main-thread sample | 64% | 21% | −43 percentage points; not whole-computer CPU/GPU or battery. |

Normal persistent Chrome profiles reused engine/package/boot resources with zero transfer on repeat visits. Incognito retention was unreliable for the large WASM response and was excluded from the normal-profile claim. Menu samples stayed near 100% main-thread usage in the automated environment. Heap readings fluctuated; no total-memory reduction was established. Three-size comparisons reported fixed-seed differences above six summed RGB levels in less than 0.003% of pixels. These bounded visual checks do not prove universal visual equivalence. [S04]

For historical context, the earlier 127-hex terrain sandbox recorded four regenerations at 116–120 ms synchronously and 252–256 ms through the first rendered frame; a five-second orbit recorded 120.2 average engine FPS, 8.13 ms median and 10.73 ms p95 frame interval at 1920×1080 on Apple M5. This is a different scene/workload. [S04 “Verification”]

#### I. Network and release verification

**HISTORICAL:** the November 30 public-release record describes completed two- and five-player transport suites through staging and the public WebSocket endpoint. A separate rendered five-seat browser test used two rounds and ten starting Energy, drew two empty cards, refreshed into the same seat at the same farm with seven Energy, and completed with five zero-gold ties. Solo launch also worked with the isolated multiplayer service stopped. [S04 “Public online multiplayer release”]

December 1 records add a real JSON projection regression, catch-up behind a participating human fight, stale spectator replacement, action acknowledgment/rejection and ten-second timeout recovery. The release record says these passed the pinned validator and staged/public complete-match checks. These are correctness/acceptance tests, not load testing or a measured uptime guarantee. Configured limits of 20 rooms and 100 connections are not verified concurrent capacity. [S04; S02]

#### J. Available experimental scale

Other **HISTORICAL** records demonstrate breadth, but should not be combined into an overall independent sample count:

- The default Energy/farms Large Study template completed 12,300 matches across 72 setups, with six finalists plus the current setup entering fresh-seed validation. Browser checks covered pause/resume, exports and applying the selected map/profile. [S04 “Large Study”]
- Twenty settings-search presets completed 2,088 simulation games in a smoke run. This verifies the search workflow at small screening/validation settings, not balance of all candidates. [S04 “Settings search presets”]
- Python suite totals grew across historical stages (for example 99, 130, 148 and 153). These are suite snapshots, not disjoint batches of distinct tests. [S04, S07, S08]

### 3.3 Design changes made in response to testing — 8 points

Use the following as the backbone for the report’s iteration discussion. It separates observed defects and study findings from preference-driven work.

| Problem | Test / observation | Result | Change / decision | Verification and limit |
| --- | --- | --- | --- | --- |
| Shallow farming paid much more than fixed deep routes | Matched deck screen and holdout | Route mean spread 11.85 gold before, 5.42 after | Selected revised deck mix | Historical 100-game holdout; fixed policies only. S04 “Dice deck balance.” |
| Deep routes could lack an effective opening | Energy/farm-location screen plus fresh confirmation | Four starting Energy increased deep banking in both recorded lineups; off-lane shallow farm collapsed shallow win share | Start at four, keep refill two and retain shallow farm placement | 120 matched games per policy/lineup. S04 “Opening Energy and farm placement.” |
| Gear’s benefit could be outweighed by price and detour | Shop-policy comparisons | Lower knockdowns could coincide with lower scores; opening deep Sword/Shield routes often failed to mine deep | Tested discounts/field purchases; rejected a shop relocation that worsened score | Multiple seed blocks; some Boots estimates include zero. S04 shop entries. |
| Default bots ignored boss fights | Initial 100-game run | Zero attempts despite 875 duels | Tested boss timing/strength, rolled profiles and selective prepared-fight policy | Fresh 1,000-game Python/native studies met old target. S07. Current combat differs. |
| Zone 2 choice failed to reflect reward settings | Abundant versus rare Treasure comparisons | Draw totals responded to reward probability | Deck-aware route forecasts and actual per-zone draw reporting | Eight games/setting/engine; retained regressions. S08. |
| New Web package existed but browser retained old HUD | Browser still showed old controls after rollout | Matching origin bytes alone did not prove visible client update | Content-derived package filename and cache revalidation | Fresh public browser displayed Controls and Escape worked. S11. |
| Draw action and stacks were hard to read | First windowed UI pass | Icon-only Draw caption and stack labels were insufficient in review | Restore visible caption, clarify labels and compress turn/status layout | Six inspected final captures. S09. Engineering visual review, not novice study. |
| Cave scenery intersected walkway | Close-up renders and floor-bound inspection | Cave floor cut through side walkways | Derive floor from board bounds and move/clear side scenery | Clearance assertions plus windowed views. S10. |
| Seven actions occupied too many rows | Multi-size windowed fixture | Three rows at 800×600 and two at 1152×720 | Shorten captions, narrow Teleport slot and reduce slot font | Final two/one-row layouts. S10. |
| JSON erased typed hand-array information | Real JSON/WebSocket regression | Typed gold-total helper rejected carried Treasure array | Rebuild integer arrays at projection boundary | Round-tripped JSON and transport regressions. S04 December 1 synchronization entry. |
| Clients replayed old turns behind combat | Queued-fight/catch-up tests | View lag and stale spectator playback | Coalesce public snapshots, preserve participant encounters, add Skip to live | Regression and staged/public matches. S04. |
| Excess rendering/startup/download work | Profiling and HTTP/browser checks | High draw-call counts, disposable board construction and large engine transfer | Batch compatible geometry, cache portraits/stationary work, defer combat, gzip and hash assets | Lower work/bytes, but mixed timing results; no blanket FPS/memory claim. S04. |

**Preference-driven changes:** removal of risk/Exit/boss forecasts, location-and-site-only hover, camera access under menus, per-zone stacks, bounded randomized sites, BG3-inspired action organization and clearer die-face presentation were explicit user requests or selected options. Their regression checks establish implementation behavior; they do not establish that a controlled user study proved the design superior. [S09–S11]

## 4. Revised Design & Prototype — 20 points

### 4.1 Prototype — 10 points

**INSPECTED:** [project configuration](../../project.godot) launches the [Dice Expedition scene](../../game/presentation/dice_expedition.tscn), uses Compatibility rendering and caps rendering at 60 FPS. The [settings](../../game/simulation/dice_expedition_settings.gd) and [rules](../../game/simulation/dice_expedition_rules.gd) contain the current numerical defaults. Source presence does not substitute for a fresh executable acceptance run.

| Subsystem | Current documented design | Evidence |
| --- | --- | --- |
| Board | 6×10 squares; Surface and three underground bands; fixed gates with bounded seeded site placement or Custom map. | S01/S02; board generator. |
| Interaction | Camera inspection, highlighted legal moves, contextual Draw, three board-side stacks, dialogs and equipment cards. | S01; S09/S10. |
| Simulation | Owns Energy, decks, cards, dice, turns, collapse and scoring; receives actor/revision/action commands. | S02; match source. |
| Persistence | Resolved layout and accepted journal, independent RNG/deck state, validation before replacing a live match; legacy resolvers. | S02; save tests retained. |
| Opponents | Five styles × four secondary preferences; one–four planning turns, Standard two; public information plus own hand. | S01/S02; S04 studies. |
| Online | Server-authoritative private rooms, recipient projections, private seat tokens, reconnect and independent encounter playback. | S02; S04 release records. |
| Delivery | Godot native/Web game; separate Python Balance Lab and historical Mac installer. | S07/S12. These are different artifacts. |

The simulation/presentation split permits testing rules without rendering and prevents animation speed or Skip from changing committed results. Bots use the same legal command boundary as people. Invalid commands must leave state and randomness unchanged. These are core engineering decisions supported by architecture and retained tests. [S02, S05]

#### Retained figure candidates

**RETAINED and visually inspected during this collection:**

![Retained prototype board illustration](../../portfolio/dist/assets/expedition-board.jpg)

*Figure candidate 1. Retained portfolio image showing colored underground bands, site labels, gates, Surface pawns and surrounding cave. Capture date, source build, seed and exact rule version are unverified. Use as a prototype illustration, not as a newly captured current-build test result.*

![Retained combat arena illustration](../../portfolio/dist/assets/expedition-arena.jpg)

*Figure candidate 2. Retained portfolio image showing a prospector, monster and two dice. It does not show the complete current combat HUD or prove correct arithmetic. Capture date and build identity are unverified.*

For a submitted report, add fresh labeled screenshots of setup, a legal Draw, opposed totals, collapse and final standings if current-build visual evidence is required. No new captures were generated for this packet.

### 4.2 Final game rules — 5 points

The following summarizes the **current documented default digital prototype**, not a claim that balancing is final. Custom setup can change settings. Sources: S01 “Current Dice Expedition in Godot,” S02, inspected settings/rules. S15’s sequential combat instructions must not replace these opposed-roll rules.

| Topic | Current default |
| --- | --- |
| Players / rounds | Local setup 1–5 seats, any human/bot mix; private online 2–5 humans; 15 rounds by default. |
| Start / refill | Start at shared Surface Exit with 4 Energy and no gear. Later rounds add 2, capped at 10; Energy Canister adds one extra. |
| Move | Pay 1 Energy for a legal destination up to two orthogonal walking squares away, four with Boots; Speed doubles the next Move’s range. Gates constrain crossings. Pawns may be passed, but only the Exit supports a shared landing. |
| Mining | Regular mine: 1 Energy/one card. Farm: 2 Energy/up to two cards. Each site once per player per round. Movement itself draws nothing. Resolve cards in order; knockdown interrupts remaining draws. |
| Decks | Three shared 50-card decks, no refill. Treasure counts 15/23/28 and values 4–5 / 3–6 / 8–12 by zone. |
| Banking / shops | Touching Exit banks carried gold; play may continue. Starter Sword/Shield cost one gold, Boots two at Surface, blacksmith upgrades two per level up to shop zone. Exact-value payment spends carried before banked gold. |
| Entrance reward | First deep entrance visit grants one Energy Tonic per player; no deep cache. |
| Opposed combat | Both sides roll d6 each exchange. Player total adds Sword 2/3/4, Bow +1 and armed opening Grenade +4; enemy total uses its rolled-face profile. Higher total damages loser by the difference; loser's Shield blocks 2/3/5 with minimum one damage on a non-tie. Equal totals deal zero. |
| Knockdown | A hit reducing Energy to zero drops carried gold, pushes the player back one zone and ends their turn. Banked gold and equipment are retained. |
| Duels | Pay 1 Energy to challenge an eligible adjacent rival in the same underground zone, subject to legal-action requirements. Winner takes carried Treasure; loser retreats and forfeits their remaining turn that round. |
| Boss | Appears at Zone 3 gate at start of Round 12; 32 HP, face attacks 1/1/2/4/7/9, 35-gold banked hoard. Challenge from its tile or an adjacent tile in its zone for 1 Energy when legal; each attempt starts at full HP. |
| Collapse | One shared end-of-round roll in Rounds 12–15, thresholds 5+, 4+, 3+, 2+. Success closes threatened zone and advances boss. Zone 3/2 ejection loses up to 2 Energy and lowest carried cards until at least 2 gold is lost or none remains. Third collapse seals entrance and kills underground players. |
| End / scoring | Boss kill ends immediately; killer and living Surface players qualify. Otherwise living Surface players qualify after Round 15. Rank by remaining banked gold, sharing ties. |

Default deck composition, confirmed in rules/source text:

| Zone | Treasure | Monsters | Items | Nothing | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 15 | 10 | 10 | 15 | 50 |
| 2 | 23 | 13 | 10 | 4 | 50 |
| 3 | 28 | 17 | 5 | 0 | 50 |

Save compatibility matters: current architecture records Godot save version 4 and Python journal version 6 for opposed rules. Older saves intentionally keep earlier combat/movement/deck behavior. A valid historical replay is not evidence that a new match uses the historical resolver. [S02]

### 4.3 Recommended changes to prototype in final design — 5 points

These are **PROPOSED**, not new approved gameplay requirements:

1. Run human playtests of the current opposed-combat/generated-board version. Measure teaching/setup time, completion, rule interruptions, first banking, deepest zone mined, purchase decisions, endgame eligibility and explanation of combat totals.
2. Re-establish current balance baselines with fixed source/build, policy, map and seed blocks. Retest boss attempts/kills, route/payoff distribution and gear choices; historical 5–8% boss results no longer establish current performance.
3. Check whether generated layouts change route fairness or reward access. Pair candidate changes on the same seed/map/lineup and reserve fresh validation seeds.
4. Preserve logs and figures in durable, versioned report artifacts with hardware, dimensions, build identity and configuration metadata. Establish a reviewed source baseline before claiming reproducible release provenance.
5. Resolve the tabletop draft/current digital combat mismatch before using the draft for physical testing. If the course requires a physical prototype, confirm and build/document the required components separately.
6. Test narrower/portrait displays and novice input behavior before expanding usability claims. Recheck real browser load timing on target devices; cache hits and fewer draw calls alone do not prove improved experience.

## 5. Conclusions & Next Steps — 10 points

### 5.1 Summary of results — 6 points

The records support a development narrative in which a broad civilization design became a functioning expedition ruleset with a separate experimental laboratory, deterministic simulation, automated opponents and documented network delivery. The strongest quantitative findings concern specific tested policies: route payoff changes after deck tuning, probability-sensitive mining, selective boss participation, personality differences and reduced rendering/download work. [S04, S07, S08]

The evidence also shows tradeoffs. Equipment can reduce knockdowns while lowering score; more exploration and gold can accompany lower qualification; deeper bot planning did not consistently win more; and lower rendering work did not demonstrate improved frame intervals. These findings make a stronger engineering evaluation than an unsupported claim that every revision improved the game.

The original civilization research, seasons and catastrophe-objective milestones cannot be marked complete from the current expedition’s existence. Automated studies do not establish human enjoyment, comprehension, teaching time or physical-build compliance. Recorded public deployment success does not prove the service is available today.

### 5.2 Next steps — 4 points

| Priority | Evidence still needed / next activity | Success criterion for reporting |
| --- | --- | --- |
| 1 | Obtain the complete assignment requirements and rubric top portion. | Identify required audience, format, voice/tense, page limits, citations and any physical deliverable. |
| 2 | Gather any real human playtest records; otherwise conduct a current-build study. | Label actual participants, methods, sample size, rule version, observed time and feedback; do not substitute AI agents for humans. |
| 3 | Establish a current source/build/preset identity and retain fresh test outputs. | Every new result traces to exact code/configuration; report failures and unavailable checks. |
| 4 | Repeat current opposed-combat balance comparisons on reserved seeds. | Boss, route, gear and qualification metrics have explicit denominators and uncertainty, with policies stated. |
| 5 | Capture current prototype figures and any physical build. | Each figure has a caption, build/date, relevant settings and an explained purpose. |
| 6 | Write report narrative from this packet and audit citations. | Every rubric row addressed; proposals and missing evidence stay explicit. |

## 6. Writing and formatting — 10 points

The visible rubric awards four points for voice, tense, person, grammar and spelling, and six for organization/formatting. It does not reveal the instructor’s exact required voice or person. Use consistent technical language, past tense for completed methods/results, present tense for the described design and conditional wording for proposals; confirm any course-specific requirement before submission.

- Keep the rubric’s headings and distinguish Summary results from the more reflective Conclusions results.
- Number tables/figures in the submitted report, include units and explain denominators. Percentages and percentage-point differences are different.
- Define Energy, carried gold, banked gold, qualification, Surface finish, card draws and split-win share before using them as metrics.
- Cite a source beside each result. File-based handoffs are project evidence; add any instructor-required reference style separately.
- Identify personal/team contributions from actual records. This packet does not establish team-member names, hours or individual ownership of every change.
- Preserve negative results and uncertainty. Do not add overlapping test counts, conflate seeds with players, or describe estimated tabletop time as observed time.

## 7. Evidence availability and collection checks

### 7.1 Retained artifacts checked December 2

| Artifact | Fresh observation | What it does not prove |
| --- | --- | --- |
| Seven dated handoff reports, S06–S12 | Present; relevant requirements, results and source-limit sections reviewed. | Complete original chat archives or independent reproduction of each result. |
| Blind AI playtest JSON | Parsed successfully; version 1; 23,104 bytes; 286 command entries. | Fresh successful replay or applicability of old rules to current matches. |
| No-cache preset JSON | Parsed; 1,245 bytes; version 4; current stored settings include 4 starting Energy and revised Treasure values. | Byte-for-byte preservation of the preset used by every earlier study. |
| Combat preset JSON | Parsed; 1,377 bytes. | New execution or current-policy balance. |
| Rolled-combat preset JSON | Parsed; 1,438 bytes. | Current opposed-combat results. |
| Historical Mac DMG | Present; 46,646,449 bytes; SHA-256 matched S07. | Fresh launch, Intel execution, notarization or current Godot features. |
| Two portfolio JPEGs | Present and visually inspected; board and arena subjects identified above. | Capture date, source version or fresh runtime correctness. |
| Current source/tests/config | Relevant rule defaults, test entry points, validator and launch/rendering settings inspected. | A passing current validator. |
| Git baseline | `git ls-files` returned no files; `git log` reported no commits on main. | Absence of commits in other repositories/checkouts. |

Mac artifact: [historical installer](../../builds/balance-lab-macos-2bbfecb/Age-of-Collapse-Balance-Lab-macOS.dmg). Fresh checksum:

```text
c0c6c5c8754691b0c4c141a68f0819c6d8384b74f9b10f87cb62be563d22d6cf
```

The handoff associates it with the standalone Python checkout at `2bbfecb`. No remote fetch, mounted-image inspection or installer execution was done for this packet. The binary is ignored by Git and should not be assumed to accompany a shared repository copy.

### 7.2 Temporary evidence availability

A path scan of STATUS and the seven handoffs extracted **29 distinct literal `/tmp/` references**, excluding wildcard/brace/comma patterns; none existed at inspection time. This is a bounded check of extracted literal paths, not an exhaustive filesystem recovery attempt or proof that no copy survives elsewhere. Pattern references to capture families were not expanded into fabricated files.

| Historical evidence family | Representative unavailable path(s) | How to cite now |
| --- | --- | --- |
| Loading deployment | `/tmp/aoc-loading-public-check.json`, `/tmp/aoc-loading-public-browser.json` | Cite S04’s deployment record; mark original artifact unavailable. |
| Loading performance | `/tmp/aoc-loading-browser.json`, `/tmp/aoc-loading-native-before.log`, `/tmp/aoc-loading-native-after.log` | Cite S04 measurements as historical, not fresh logs. |
| Rendering comparison | `/tmp/aoc-render-comparison.json` | Cite S04; do not claim the raw comparison JSON was inspected. |
| Boss calibration | `/tmp/aoc-native-combat-heldout40.log`, `/tmp/aoc-enemy-calibration.jsonl` | Cite S07 and its limitations. |
| Board/UI captures | `/tmp/aoc-windowed.log`, `/tmp/aoc-dock-validation-final.log`, `/tmp/aoc-top-face-validate.log` | Cite S09/S10 retained narrative/tool-output account. |

No raw CSV or JSONL study output was identified by the targeted extension inventory under `docs/reference`, `builds` and `outputs`. This does not cover Docker volumes, other workspaces, arbitrary filenames or external storage. Large Study export support is documented; a specific export cannot be claimed retained merely because the feature exists.

### 7.3 Fresh checks versus historical checks

This collection performed read-only source/document review, JSON structure/count checks, artifact existence checks, SHA-256 verification, Git/configuration inspection, image viewing, arithmetic checks and final document-link verification. It did **not** rerun `sh tools/validate.sh`, Python gameplay suites, simulations, browser acceptance, deployment checks or human tests. This is a documentation-only change; no code validation pass is claimed.

The hosting handoff separately records Compose configuration parsing success on December 2, followed by runtime checks failing because the Docker socket was unavailable and host requests failing DNS resolution in that environment. Those results leave availability unresolved; they do not establish a public outage. [S12 §7]

### 7.4 Rubric coverage checklist

“Covered” below means supporting material has been collected, not that grading points are guaranteed.

| Grading row | Points | Packet location | Coverage / gap |
| --- | ---: | --- | --- |
| Voice, tense, person, grammar and spelling | 4 | §6 | Guidance collected; instructor-specific voice/person unknown. |
| Organization and formatting | 6 | §6 | Rubric structure used; submission formatting requirements missing. |
| Introduction | 2 | §1.1 | Project purpose and limits covered. |
| Summary of work done | 4 | §1.2 | Subsystems and development covered. |
| Summary of results | 4 | §1.3 | Supported quantitative highlights covered. |
| Preliminary design process | 5 | §2.1 | Timeline/alternatives covered; complete original interview missing. |
| Preliminary design description | 5 | §2.2 | Concept and prototype values covered. |
| How design meets requirements | 7 | §2.3 | Project traceability covered; full course requirements absent. |
| Preliminary game rules | 3 | §2.4 | Versioned civilization/expedition distinctions covered. |
| All testing performed | 10 | §3.1 | Available-record inventory; exhaustive original-run audit unavailable. |
| Testing results and discussion | 12 | §3.2 | Tables, interpretation, contrary outcomes and limits covered. |
| Design changes in response to testing | 8 | §3.3 | Linked iteration chains; preference changes distinguished. |
| Prototype | 10 | §4.1 | Source and illustrative images; fresh demo/physical evidence missing. |
| Final game rules | 5 | §4.2 | Current digital defaults summarized; tabletop conflict flagged. |
| Recommended final-design changes | 5 | §4.3 | Evidence-based recommendations listed as proposals. |
| Conclusions summary of results | 6 | §5.1 | Conclusions and limits covered. |
| Next steps | 4 | §5.2 | Prioritized evidence and validation work covered. |
| **Total** | **100** | | Visible row totals reconciled. |

The most consequential gaps are the complete course specification, human testing, current-build rule/balance validation, exact source provenance, and durable raw experimental logs. None should be filled with invented results.
