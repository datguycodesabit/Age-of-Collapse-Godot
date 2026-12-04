# Age of Collapse — physical game design and balance evidence packet

Prepared December 2, 2026 · ENGR 1200 Development & Testing Report

**Focus:** changes to the board layout, card decks, printed values, resource economy, movement, combat and collapse rules. The digital simulator is the experimental tool used to evaluate these game-design variables. The report’s subject is the playable board game and how its design changed in response to testing.

“Physical change” below identifies what would change on the board, cards, player sheet or rulebook. Available records establish rules and simulated tests; they do **not** establish that every revision was manufactured, printed, or played by people at a table. No new game tests or physical build were performed for this packet. The earlier broad software collection is retained in the [supporting appendix](2026-12-02-software-and-project-history-evidence-appendix.md).

## Source key and evidence labels

| ID | Source | Use |
| --- | --- | --- |
| S01 | [Game Design Document](../GDD.md) | Original concepts, historical rules and current default expedition rules. |
| S02 | [Architecture](../ARCHITECTURE.md) | Reproducibility, independent rule resolution and experiment boundaries. |
| S03 | [Implementation plan](../IMPLEMENTATION_PLAN.md) | Acceptance criteria; not proof of completion. |
| S04 | [Project status](../STATUS.md) | Dated balance studies and design changes. Cite the named study heading. |
| S05 | [Decisions](../DECISIONS.md) | Design rationale and separation of historical/current rules. |
| S06 | [Foundation/design history handoff](2026-12-02-foundation-and-phase-planning-engineering-report.md) | Earlier civilization concept and incomplete interview provenance. |
| S07 | [Combat/boss handoff](2026-12-02-combat-boss-mac-release-engineering-report.md) | Enemy profiles, boss settings and calibration results. |
| S08 | [Deck-aware policy handoff](2026-12-02-zone-2-deck-aware-bots-engineering-report.md) | Simulator behavior checks; methodological support, not a physical design change. |
| S09 | [Generated-board handoff](2026-12-02-dice-expedition-board-usability-engineering-report.md) | Bounded site placement, fixed gates and structural checks. |
| S13 | [Blind five-seat playtest notes](../../outputs/local_web_simulator/playtests/blind_five_player_20261122_notes.md) | One AI-agent match and decision observations. |
| S15 | [Tabletop playtest rules draft](../PLAYTEST_RULES.md) | Board diagram, material inventory and deck recipes; its sequential combat is older than current opposed combat. |

**HISTORICAL:** numerical outcomes recorded in a prior handoff or STATUS; not rerun here. **RETAINED:** a source/artifact exists; presence does not reproduce a test. **INSPECTED:** source/rules text checked. **DERIVED:** arithmetic from cited values, not an experiment. **PROPOSED:** future work or unverified physical implementation. Sources have different rules/policies; do not combine their samples or describe them as one final version.

## 1. Summary — 10 points

### Introduction — 2 points

Age of Collapse evolved from a civilization survival concept into a cave-expedition game in which players spend Energy to move, mine and fight, then return to the Surface to bank gold before the cave closes. The design problem is to make shallow farming, deeper exploration, equipment purchases and boss challenges meaningful alternatives. Board distance, reward probability, combat risk and the return deadline interact: a larger reward has little value if reaching it prevents the player from returning safely. [S01, S06]

The report should emphasize the engineering of those interacting variables. The original 60-minute match and 15-minute teaching targets are untested targets. Model-estimated durations are reported separately from observed human play time. The complete instructor requirements and any physical-build specifications are not available in the grading screenshot.

### Summary of work done — 4 points

| Design work | Physical expression | Evidence available |
| --- | --- | --- |
| Repositioned farms and mines | Change printed site coordinates or move site markers. | Matched layout/cache trials and farm-route studies. S04. |
| Changed deck mixes and treasure ranges | Replace/relabel Treasure, Monster and Nothing cards within 50-card decks. | Fixed-route holdouts and later deck-activity studies. S04. |
| Adjusted initial Energy, refill and mining costs | Revise player-sheet starting values and action costs. | Matched Energy comparisons and opening-route confirmation. S04. |
| Tested prices and purchasing rules | Revise shop price lists, gear cards and change-making rules. | Purchase-policy and field-shop studies. S04. |
| Changed movement accounting | Replace half-Energy individual steps with full-Energy multi-square Moves. | Rule verification; no isolated human pacing result. S04. |
| Tuned deeper-zone reward/risk | Revise enemy damage, entrance Tonic and optional cache. | Separate- and combined-condition comparisons. S04. |
| Developed monster types and boss | Print HP, six-face attack tables, hoard and challenge rules. | Gear-sensitive enemy calibration and boss studies. S07. |
| Compared match length and threat schedule | Revise round track and collapse die thresholds. | Timing model, sensitivity trials and explicit probability analysis. S04/S07. |

### Summary of results — 4 points

- A selected deck revision narrowed the tested route-mean score spread from **11.85 to 5.42 gold**. This measures assigned automated routes, not equal human strategies. [S04 “Dice deck balance”; DERIVED spread]
- In the selected layout, adding a **six-gold deep cache** raised Zone 3’s mean score from **11.38 to 15.08**, showing how strongly a guaranteed reward changed payoff. The selected no-cache preset left that reward out. [S04 “Site placement and deep cache”]
- Raising starting Energy from **two to four** increased Zone 3 banking after mining from **57% to 64%** in the lone-shallow-farmer fixed lineup, and **52% to 63%** with rotating route counts. Refill remained two. [S04 “Opening Energy and farm placement”]
- Equipment was not automatically worthwhile: a shallow Shield could reduce knockdowns while lowering average score. Some Boots score-gain uncertainty intervals included zero. [S04 shop studies]
- Older sequential rolled-combat presets produced boss kills in **63/1,000 Python games** and **54/1,000 native games**, meeting the historical 5–8% goal. These do not validate the later opposed-roll system. [S07]

## 2. Preliminary Design — 20 points

### Preliminary design process — 5 points

The original interview described civilization resources, research, neutral threats, seasons and catastrophe survival. The project later concentrated on the expedition loop. Mention that evolution briefly, then use the earliest documented expedition rules as the baseline for the detailed physical-design comparisons. A digital port or graphical upgrade is not evidence that a board-game variable improved. [S01, S06]

The expedition investigations compared route depths, reward ranges, deck counts, farm locations, equipment purchase policies and return budgets. Several studies first screened alternatives and then checked selected candidates on fresh seeds. Different experimental stages used different combat and movement rules, so each result needs its own version and conditions. Original interview answers 1–15 and the complete rating sheet are absent; requirements reconstructed from a later synthesis should be described as such. [S01, S04]

### Preliminary design description — 5 points

The expedition board has six columns and ten rows, with a Surface row and three underground zones linked by restricted gates. Players choose between repeated near-exit collection and longer trips to richer areas. Mines yield one card; farms yield two. Gear competes with banking because buying equipment spends treasure that could otherwise count toward victory. The cave threatens to close late in the match. [S01, S15]

Earlier experiments used different rules: some drew encounters on first entry, some used independent encounter probabilities rather than shared decks, movement included half-Energy steps, and gear purchases were priced by number of Treasure cards. Those mechanics were revised over time; they should not be presented as coexisting in a single baseline. The early solo prototype also had a Round 10 row-by-row boss and an Energy cap of 12, unlike the later zone-collapse game. [S01]

### How the physical design addresses requirements — 7 points

| Project goal / original requirement | Physical design response | Evidence boundary |
| --- | --- | --- |
| Player pieces and different group sizes | Shared board, player pawns, public records and private hands; tabletop draft for 2–5 people. | Actual physical construction and group-size fairness are not established. |
| Dice and high-risk attacks | d6 combat, loss of carried gold, duels and optional boss challenge. | Original civilization combat and current expedition combat differ. |
| Effect cards and tiles | Separate zone decks, Monster profiles, equipment cards, mines/farms/shops/gates. | Human readability/comprehension remains unmeasured. |
| Delayed threat and volatile ending | Round 12 warning, late collapse rolls and return-to-bank decisions. | Current cave collapse differs from the original civilization catastrophe deck. |
| Consistent actions and obstacles | Printed Energy costs, orthogonal movement, gates and closed zones. | Full civilization research/season systems are outside this expedition design. |
| Meaningful strategic alternatives | Cheap shallow collection, valuable deep Treasure, gear investment and boss reward. | Tests compare bounded policies; equal strategy strength is not established. |
| Easy setup and manageable duration | Fixed board option, three known deck recipes, round/player sheets. | No stopwatch-measured setup, teach or human match times. |
| Multiple paths to a winning result | Bank-and-escape and boss-assisted qualification; highest banked gold still wins. | Original science/territory/economy objectives are separate, unfulfilled criteria. |

Sources: S01 requirement traceability and current rules; S04 studies; S15. These are project-goal mappings, not proof of compliance with missing course specifications.

### Preliminary game rules — 3 points

Describe the earliest expedition version actually used for the chosen comparison, then identify the changed variables. For the November 22 early dice studies, players started with two Energy, received two per later round, used half-Energy movement, and banked repeatedly at Surface. In the earliest cited depth-combat study all mining sites cost two Energy. A subsequent revision reduced regular mines to one Energy while farms remained two. [S04 “Dice combat and depth balance” / “Dice mining and Energy tuning”]

Keep baseline rules attached to their own data. In particular, card-count shop prices are not gold-value prices, fixed-counter damage is not opposed damage, and a fixed map is not the later randomized layout.

## 3. Testing & Evaluation — 30 points

### Testing methods — 10 points

| Method | What changed or was measured | Why it matters |
| --- | --- | --- |
| One blind five-seat AI-agent match | Voluntary routes, first bank, gear use, final status and decision debriefs. | Identified candidate problems; not human feedback or proof of a dominant strategy. |
| Matched-seed route trials | Compare layouts, decks, Energy or gear policies with common seeds and defined opponents. | Helps separate a tested configuration effect from random outcome variation. |
| Seat / route-count rotation | Move tested roles through seats and vary how many entrants compete at each depth. | Measures contention and reduces dependence on one seat allocation. |
| Parameter screens | Explore prices, HP, Treasure ranges, site positions and Energy settings. | Finds candidates; screening is not independent final validation. |
| Fresh-seed holdouts | Retest finalists after selection. | Reduces overfitting to the selection seeds. |
| Exact combat odds | Enumerate die outcomes from HP, Energy, damage faces and gear. | Evaluates a defined fight without guessing from a small sample. |
| Action-based timing model | Assign seconds to planning/actions/combat. | Gives a pacing estimate; excludes real teaching, setup and handling time. |
| Rule verification / replay | Check costs, deck counts, collapse, scoring and repeatability. | Supports trust in the experimental tool; does not establish balanced play. |

The main dependent variables were qualified score, split-win share, Surface finish, entry/mining by zone, cards drawn, purchases, knockdowns and boss attempts/kills. A player can own banked gold but fail to qualify by remaining underground. Win share with shared ties is not simply the percentage of outright victories. Report the denominator every time. The software implementation tests belong in a methods footnote or the supporting appendix, rather than the main design-change narrative. [S02, S04]

### Results and interpretation — 12 points

#### Study 1 — Early playtest: shallow loops and unused equipment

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

#### Study 2 — Deck composition and treasure values

**HISTORICAL:** S04 “Dice deck balance,” 100-game holdout starting seed 7091221 after screening six configurations over 60 games each. Five-seat policies rotated one shallow farmer, two Zone 2 seats and two Zone 3 seats. Map, Energy, boss and prices were held fixed. Scores counted underground finishes as zero.

| Assigned route | Previous mean score | Selected mean score | Change (DERIVED) | Selected Surface finish |
| --- | ---: | ---: | ---: | ---: |
| Zone 1 farm/bank | 18.84 | 13.49 | −5.35 | 90% |
| Zone 2 | 10.97 | 16.57 | +5.60 | 98.5% |
| Zone 3 | 6.99 | 11.15 | +4.16 | 97.5% |

The spread of route means decreased from 11.85 to 5.42 gold (**DERIVED**). This is evidence of a narrower payoff spread among these fixed policies, not equal strategic value or voluntary deep exploration.

**HISTORICAL:** later Treasure tuning used 150 matched five-seat games per preset from seed 20281125. Mean card draws per game were: [S04 “Python Dice Expedition treasure balance”]

| Preset | Zone 1 before → after | Zone 2 before → after | Zone 3 before → after |
| --- | ---: | ---: | ---: |
| Default Dice | 0.07 → 19.48 | 7.01 → 8.47 | 15.61 → 13.31 |
| Rolled combat | 0.00 → 2.93 | 4.63 → 4.01 | 5.30 → 4.89 |

The revised Zone 1 deck used 15 Treasure cards worth 4–5; Zone 2 used 23 worth 3–6. Zone 3 retained 28 worth 8–12. The follow-up parity study reports different totals after additional policy/native changes; do not substitute its numbers into this before/after table. Activity distribution is not the same metric as scoring balance.

#### Study 3 — Equipment prices and shop placement

**HISTORICAL:** S04 “First shop purchase study,” 200 five-seat games per route/policy across two seed blocks, matched seeds and rotated tested seat against four fixed no-purchase routes. Table entries are mean scores under historical card-count prices.

| Route | No purchase | Opening Shield | Opening Sword | Opening Boots |
| --- | ---: | ---: | ---: | ---: |
| Zone 1 | 18.15 | 15.17 | 14.41 | 13.85 |
| Zone 2 | 19.42 | 17.24 | 15.65 | 17.52 |
| Zone 3 | 9.82 | 2.87 | 2.87 | 9.50 |

Opening Shield/Sword trips reduced the share of Zone 3 seats that actually mined there to 28.5%, versus 100% for the no-purchase route. An opportunistic shallow Shield reduced knockdowns from 0.305 to 0.150 per match, while mean score was 16.50 versus the 18.15 no-buy reference. Safer did not necessarily mean a higher score.

A separate 180-game matched comparison found two-card Zone 3 Boots scored 14.88 versus 12.98 without gear. The estimated paired gain was 1.90 gold with an approximate 95% margin of ±1.96. Because that interval includes zero, do not claim a clearly established positive effect from that comparison alone. A later 160-game confirmation reported a 2.18-gold Boots gain with margin ±2.34, also spanning zero. [S04 “First shop purchase study” and “Equipment tuning”]

Later gold-value payments and lower prices are separate revisions. Current prices cannot be assigned to the historical table. A same-day strategy dashboard study recorded a different Zone 3 Boots policy gain of 6.12 ±2.37; policy/configuration differences prevent pooling these estimates. [S04 “Gold-value shop payments” and “Strategy balance dashboard”]

#### Study 4 — Starting Energy and round count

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

#### Study 5 — Boss challenge balance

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


#### Study 6 — Physical site relocation and the deep-cache reward

**HISTORICAL:** S04 “Site placement and deep cache”; [layout comparison source](../../outputs/local_web_simulator/tune_sites.py). The selected `short-bank-mid-mines` design kept the gates and moved the Zone 1 farm from the original A4 location to A3, swapping it with the nearby mine. It moved the Zone 2 farm from the original F7 position to the F5 entrance, with regular mines on the adjacent approaches. The deep farm stayed at F10. Source coordinates are zero-based; the board labels here use A–F and 1–10. The selected farm distances were **2, 9 and 24 walking squares from Surface**, not Energy costs or straight-line distances. [S01 original standalone layout; S04; layout source]

In 180 paired five-seat games at seed 7230809, with one shallow farmer and two entrants at each deeper route:

| Selected layout | Zone 1 | Zone 2 | Zone 3 |
| --- | ---: | ---: | ---: |
| Mean qualified score, no cache | 19.39 | 19.11 | 11.38 |
| Per-seat fractional win share | 26.9% | 20.0% | 16.5% |
| Mean score when winning | 26.06 | 24.58 | 27.76 |

Adding the six-gold cache raised Zone 3 mean score to **15.08** and fractional win share to **22.4%**. That is +3.70 mean gold and +5.9 percentage points (DERIVED), not six guaranteed score points: access, survival and qualification intervene. Zone 3 already had the highest mean winning score in the no-cache lineup, illustrating the difference between high upside and a high average return.

The no-cache ranking held on a separate 200-game block. Rotating the route counts changed which depth led on wins. The selected preset excluded the cache but retained the entrance Tonic. The current preset file has since changed; it is not a frozen copy of every historical study configuration. The records do not provide a complete numeric original-map versus selected-map table here, so do not attribute all the improvement to one relocated site.

**Physical revision:** change site icons/markers and omit the cache reward. The tests establish effects in simulated play; photographs or physical play records would be needed to establish a manufactured revision.

#### Study 7 — Monster attack and an entrance Energy Tonic

**HISTORICAL:** S04 “Zone 3 combat and entrance tonic,” November 20. In that earlier model, Zone 3 monster attack changed from five to three; a once-per-player entrance Tonic restored up to three Energy. One ordinary fight then cost nine Energy, or seven with Cave Blade. These are legacy-model results, not current opposed-combat damage totals.

A matched comparison used **600 players per condition**, seed 957231 and a built-in deep route:

| Condition | Mean banked treasure | Difference from old rules (DERIVED) |
| --- | ---: | ---: |
| Old rules | 8.51 | — |
| Lower attack only | 8.81 | +0.30 |
| Tonic only | 8.86 | +0.35 |
| Both changes | 9.20 | +0.69 |

Escape remained near 71%, and Zone 3 entry stayed at **53.83%** because the fixed policy committed before encountering either change. This comparison supports an improvement in route payoff under those conditions, not greater willingness to enter. It also separates the two levers rather than changing them together without controls.

**Physical revision:** lower the relevant enemy attack values and provide a once-per-player Tonic card/check box at the deep entrance. The legacy Cave Blade and damage arithmetic should stay in this historical example, not be added to current rules.

#### Study 8 — Energy refill versus starting resources

**HISTORICAL:** S04 “Dice mining and Energy tuning.” Forty matched five-seat games per setting rotated two shallow, two middle and one deep automated route. The values below belong to an earlier rule stage than the later four-Energy opening confirmation.

| Starting Energy / refill | Zone 1 mean score | Zone 2 mean score | Zone 3 mean score |
| --- | ---: | ---: | ---: |
| 2 / 2 | 3.35 | 2.35 | 5.92 |
| 3 / 2 | 4.29 | 2.12 | 6.00 |
| 2 / 3 | 8.18 | 4.38 | 3.17 |

Raising refill strengthened shallow collection much more than the deep route in this sample. A starting resource and a repeated income change are different balancing levers: extra refill can fund many short trips across the entire game. The subsequent selected preset used four starting Energy with refill two, supported by its own confirmation table in Study 4. Do not pool the score values across the two rule stages.

#### Study 9 — An earlier/weaker boss was not a sufficient solution

**HISTORICAL:** S04 “Python Dice combat playtest,” 100 five-seat matches per setup on a common seed series starting 20261124.

| Setup | Boss attempts / kills | Surface finish | Killed by collapse | Mean score |
| --- | ---: | ---: | ---: | ---: |
| Prior Dice preset | 0 / 0 | 97.8% | 2.2% | 11.73 |
| Combat playtest | 0 / 0 | 99.0% | 1.0% | 6.63 |
| Moving boss only | 1 / 1 | 97.2% | 1.8% | 11.69 |
| Round 6 boss, 8 HP, attack 2, Round 15 bot retreat | 25 / 24 | 49.0% | 30.0% | 2.76 |

The stress case increased boss participation, but also produced much worse survival and score. It changed arrival, HP, attack and bot retreat policy together. Therefore it is a whole-configuration stress test, not proof that reducing boss HP alone caused collapse deaths. The later calibrated design instead used 32 HP, damage faces 1/1/2/4/7/9 and prepared, selective challenges. [S07]

The earlier fixed-counter boss used 24 HP and attack four. The later rolled faces still average four raw damage, but changing the distribution and combat sequence can change survivability substantially. The calibration also targeted roughly 20%/50%/75% Striker fight wins with no gear/Sword/Shield at two Energy after mining. S04 reports Striker results within seven percentage points of those targets, Tank Sword-only results 10–13 points above Shield-only, and Balanced single-gear results within eight points. This supports distinct equipment tradeoffs under the old resolver, not those exact odds in current opposed combat.

#### Study 10 — Movement accounting, collapse probabilities and rule checks

The full-Energy movement revision charged one Energy for a destination one or two walking squares away, four with Boots, and twice that range with Speed. A historical seeded five-seat verification recorded **77 Move commands**, each costing one Energy, with repeatable replay. This verifies the rule. No isolated human experiment established reduced accounting errors or faster turns. A one-square Move now costs one Energy rather than the earlier half-Energy step, so the change is not merely a cosmetic unit conversion. [S04 “Whole-Energy movement”]

The current default collapse thresholds are 5+, 4+, 3+, 2+ in Rounds 12–15. Their per-round probabilities are **1/3, 1/2, 2/3 and 5/6**. With no boss kill and the stated independent rolls, the probability of at least three successful advances by Round 15 is **47/108 = 43.52%** (DERIVED; also recorded in S07). This is the probability of entrance sealing under that schedule, not a player’s death probability. Players can leave before it happens.

The earlier standalone proposal used a flat 4+ threshold. The later schedule increases urgency as the deadline approaches. Available records do not isolate an otherwise identical flat-versus-escalating human or simulation balance comparison. Describe the probability/rule change and intent without inventing a measured fairness improvement. [S01 standalone rules; S07]

### Changes made in response to testing — 8 points

| Variable / component | Earlier or alternative setting | Revision / disposition | Evidence and interpretation |
| --- | --- | --- | --- |
| Farm/mine positions | Original A4 shallow farm, F7 middle farm | A3 shallow farm and F5 middle farm, reworked nearby mines; gates retained | Matched layout study; selected fixed farm distances 2/9/24 squares. Full original/selected effect table absent. Study 6. |
| Guaranteed deep reward | Optional six-gold cache | No-cache preset selected; Tonic retained | Cache raised Zone 3 mean from 11.38 to 15.08. This was an alternative tested, not a reward retained in current defaults. Study 6. |
| Zone 1 Treasure value | 2–5 in the site study | Intermediate 2–4 trial/preset | Fresh 300-game blocks per lineup; no same-table 2–5 control, so no isolated reduction estimate. S04 “Zone 1 middle-score tuning.” |
| Later Treasure distribution | Earlier decks/ranges | Later defaults: 15 cards at 4–5, 23 at 3–6, 28 at 8–12 | Later 150-game/preset activity comparison. Current ranges supersede intermediate 2–4. Study 2; S01. |
| Regular mine cost | All sites two Energy in early dice study | Mine one / farm two | Gives one-card mines the same nominal Energy/card as two-card farms. Follow-up Energy trials do not isolate this change alone. S04. |
| Initial Energy | Two | Four, refill remains two | Higher deep banking after mining in both recorded fixed lineups. Study 4. |
| Recurring refill | Two versus three | Selected preset retained two | Earlier three-refill trial favored shallow scoring and reduced deep mean score. Different rule stage from later confirmation. Study 8. |
| Entrance recovery / deep enemy | Attack five; no guaranteed Tonic | Attack three in legacy model; once-per-player +3 Energy Tonic | Separate/combined conditions improved mean banked treasure, not entry rate. Study 7. |
| Equipment price | Historical Sword/Shield two cards, Boots three in first-study baseline | Tested one/one/two cards; later gold-value one/one/two with change | Price trials show route-specific tradeoffs. Current gold prices are a separate purchasing-rule revision. Study 3; S04. |
| Gear values | Earlier gear settings | Rolled preset Sword +2/+3/+4, Shield 2/3/5 | Gear-sensitive enemy calibration; not proof of same odds after opposed combat. S07. |
| Shop location | Pilot moved Zone 2 blacksmith toward farm | Rejected; retained map for that study | More purchases accompanied worse scores. S04 “Equipment tuning.” |
| Shallow farm access | Tested off-lane placement with three starting Energy | Rejected; kept shallow farm | Lone shallow farmer split-win share fell to 1.7% in holdout. Study 4. |
| Boss difficulty/timing | Early weak stress boss; later 24-HP fixed boss | 32-HP rolled boss selected; keep late threat | Stress test survival tradeoff and subsequent old-resolver validation. Studies 5/9. |
| Combat procedure | Player-first strikes, enemy counters if alive | Later simultaneous opposed totals; tie no damage | Rule change and cross-engine odds checks; new balance baseline still needed. S04 “Opposed combat and Docker website.” |
| Round limit | Sensitivity trials at 14/15/16/18 | 15 recommended/retained | Estimated duration and deep-return tradeoff; 14-round trial also changed policy return buffer. Study 4. |
| New-board site counts | Fixed authored site positions | Later bounded randomized sites with fixed gates/nearby farms | 100-seed structural checks, not measured fairness improvement. S09. |

These rows distinguish selected rules, intermediate experiments, rejected alternatives and later revisions. They are not a promise that every numerical change was independently tested or physically fabricated.

## 4. Revised Design & Prototype — 20 points

### Physical prototype description — 10 points

The retained tabletop draft describes the following buildable component set. Treat it as a documented specification until photographs, printed parts or table-play records confirm construction. [S15]

| Component | Quantity / content | Variable it represents |
| --- | --- | --- |
| Board | Six columns × ten rows; Surface and three underground zones | Route length, bottlenecks, site access and return distance. |
| Zone cards | Three decks of 50, with distinct/opaque backs | Reward probability, combat frequency, finite shared depletion and hidden information. |
| Pawns | One per player, plus one boss marker | Position, competition, legal adjacency and threat location. |
| Player sheet | Energy, carried/banked gold, gear, used sites and one-time Tonic | Resource accounting and per-round limits. |
| Gear/shop reference | Prices, Sword/Shield levels, Boots and consumable effects | Purchase opportunity cost and equipment effectiveness. |
| Die | d6; opposed exchanges require one roll per side | Combat and shared collapse uncertainty. |
| Track / covers | Rounds 1–15, strips covering collapsed zones | Deadline and irreversible loss of access. |

For the selected **fixed-map** design, the draft records gates A1↔A2, F4↔F5 and A7↔A8; farms A3/F5/F10; mines D3/A4/E5/F6/B9/E9; Exit/shop A1 and underground shops F4/A7/A8. The later digital generator varies underground sites and therefore is a separate board configuration. A3, F5 and F10 are fixed-map examples, not guaranteed farm coordinates on generated boards. [S15; S01]

A useful physical before/after figure would place the original and selected board side by side, with arrows A4→A3 and F7→F5, the unchanged gates and labeled shortest walking distances. This figure is recommended; it was not generated or photographed in this packet. Do not illustrate a historical layout experiment with an unlabeled later randomized board.

### Revised / final game rules — 5 points

These are the **current documented default expedition rules**, not a claim that balancing is complete. For a physical test, use this declared version consistently and resolve the older tabletop draft’s sequential-combat conflict first. [S01]

| Variable | Current default |
| --- | --- |
| Match | Up to 15 rounds; tabletop draft 2–5 people. |
| Energy | Start four, later refill two, cap ten; Canister adds one extra refill. |
| Movement | One Energy for up to two orthogonal walking squares, four with Boots; Speed doubles next Move range. Cross zones only at gates; only Exit supports shared landing. |
| Mining | One Energy/one card at mine; two Energy/up to two at farm. Once per site/player/round, no draw on movement; knockout interrupts the batch. |
| Banking / shop | Exit banks carried gold; play continues. Starter Sword/Shield one gold, Surface Boots two, upgrades two per level within shop tier; exact value with change, carried before banked. |
| Combat | Both sides roll. Player adds gear; monster uses its face table. Higher total damages loser by difference; Shield blocks 2/3/5 with one minimum damage on non-tie. Tie deals zero. |
| Sword / Bow / Grenade | Sword adds 2/3/4; Bow +1; armed Grenade +4 in opening exchange. |
| Defeat | Lose carried gold, retreat one zone and end turn; preserve banked gold and gear. Duels transfer carried Treasure to winner and forfeit loser's remaining turn that round. |
| Deep reward | First entrance visit gives +3 Energy Tonic for later use, once per player; no cache. |
| Boss | Round 12 arrival, 32 HP, attacks 1/1/2/4/7/9, 35 banked gold for a kill; challenge costs one Energy when legal and starts at full HP. |
| Collapse | End-of-round d6 thresholds 5+/4+/3+/2+ in Rounds 12–15; success closes one zone. Earlier-zone ejection loses up to two Energy and lowest carried cards until at least two gold lost or no cards remain. Third closure eliminates underground players. |
| Victory | Boss kill ends immediately; killer and living Surface players qualify. Otherwise living Surface players qualify at deadline. Rank remaining banked gold, share ties. Boss killer is not automatically winner. |

Current deck recipes:

| Zone | Treasure count / value | Monster | Item | Nothing | Total |
| --- | --- | ---: | ---: | ---: | ---: |
| 1 | 15 / 4–5 gold | 10 | 10 | 15 | 50 |
| 2 | 23 / 3–6 gold | 13 | 10 | 4 | 50 |
| 3 | 28 / 8–12 gold | 17 | 5 | 0 | 50 |

**DERIVED balancing interpretation:** assuming uniform Treasure values, the initial Treasure-only expected payout per blind card is **1.35 / 2.07 / 5.60 gold** by zone: Treasure probability × mean Treasure value. This excludes Monster bounties, damage, gear, travel, item value, depletion, competition and failure to bank. It explains why raw deck value is a design lever without claiming those numbers are expected qualified scores or net profit. [S01; inspected rules source]

### Recommended changes / final-design work — 5 points

1. Reconcile and print one physical rule version, especially opposed combat, exact shop payment and the selected fixed/generated map. Do not combine old sequential-combat odds with new opposed rules.
2. Make sites modular during physical tests so farm, mine and shop positions can change without redrawing the entire board. Use replaceable value/profile labels for candidate decks and enemy cards. These are proposed prototyping methods, not claims of existing parts.
3. Collect real human data on current rules: teaching/setup/match times, rule interruptions, first bank, deepest zone mined, purchases, reasons for retreat, collapse and final eligibility. Identify participant count and actual observed sessions.
4. Repeat current-version matched balance studies using reserved seeds and fixed policies, then verify voluntary choices with people. Measure both payoff and willingness to choose deeper routes; they are different outcomes.
5. Test one parameter at a time when estimating causation, or declare a multi-variable preset comparison explicitly. Keep prices, currency, board, combat version, player count and policy consistent within a comparison.
6. Compare generated boards with the selected fixed board before claiming random setup is fairer or more replayable. Existing 100-seed checks establish structural bounds, not fairness or enjoyment.

## 5. Conclusions & Next Steps — 10 points

### Summary of results — 6 points

The strongest engineering evidence concerns **changes to what players can do and what those choices cost or return**. Site relocation changes travel investment; deck composition changes encounter odds; Treasure values and cache rewards change return; Energy affects opening access and repeated trips; equipment competes with scoring; combat settings and collapse rules change survival risk.

Testing supported several bounded conclusions: route-score spread narrowed after a selected deck change; a guaranteed deep cache strongly increased deep payoff; more initial Energy helped tested deep banking; cheaper or safer equipment was not always score-positive; and an early weak boss could increase attempts while making survival worse. Rejected configurations are useful evidence of iteration. These findings do not establish a universally balanced game, and changes to bot intelligence are methodological changes rather than physical game revisions.

The current opposed-combat and randomized-board version needs its own balance and human-play evidence. Historical studies remain useful for explaining the design process, with the original versions and limitations stated. No new physical prototype, experiment or participant result is claimed by this packet.

### Next steps — 4 points

| Priority | Action | Report evidence produced |
| --- | --- | --- |
| 1 | Confirm complete course requirements and document the actual physical prototype. | Component inventory, dimensions/materials/costs if required, photographs and build revision. |
| 2 | Freeze a physical rule/deck/board version. | Dated board diagram, card counts/values, price sheet, combat profile and round schedule. |
| 3 | Run human sessions and preserve individual records. | Observed teach/setup/match time, choices, scores, failures and feedback. |
| 4 | Compare one candidate revision against baseline under stated conditions. | Before/after parameter, hypothesis, method, sample, outcomes, decision and limits. |
| 5 | Photograph revised parts and explain their effect. | Visible link between evidence and board/card/player-sheet changes. |
| 6 | Write the final report using rubric headings and cite sources. | A coherent physical-design development story, with simulator internals in an appendix. |

## 6. Report writing and grading coverage

The visible rubric totals 100: Summary 10, Preliminary Design 20, Testing & Evaluation 30, Revised Design & Prototype 20, Conclusions & Next Steps 10, and writing/formatting 10. Each content row is represented by a subsection above. The screenshot awards four points for voice/tense/person/grammar/spelling and six for organization/formatting, but does not state a required voice or person.

For each design iteration use this sentence pattern: **“The [component/rule] changed from [baseline] to [candidate] because [observed problem]. In [sample and method], [metric] changed from [before] to [after]. We [selected/rejected/retained] the change because [tradeoff], subject to [limitation].”** Use “we” only if appropriate to actual authorship and the course style; do not invent team contributions.

Useful report-ready example:

> In matched automated route trials, a revised zone-deck configuration reduced the difference between the highest and lowest route mean scores from 11.85 to 5.42 gold. The revised scores were 13.49, 16.57 and 11.15 for Zones 1–3. The selected deck mix therefore produced a narrower payoff spread among the tested strategies, although Zone 2 still led. Because routes were assigned, the experiment did not show whether human players would voluntarily explore deeper zones. [S04, “Dice deck balance”]

Avoid reporting Docker deployment, frame rate, caching, networking, code test totals or stronger bot search as the primary physical-design results. Preserve them only where they explain experimental reliability or satisfy a separate software-report requirement. Their evidence remains in the supporting appendix.

## 7. Evidence limits and verification for this revision

- All numerical study outcomes above are historical records, not fresh experiments. The retained [AI match journal](../../outputs/local_web_simulator/playtests/blind_five_player_20261122.json) contains 286 commands; the players were AI agents. Human playtest data was not located in the inspected sources.
- Earlier artifact checks found the source reports, configs and journal, while the 29 extracted literal temporary log/capture paths were absent. Original raw trial records cannot be reconstructed from the narrative alone.
- Current stored presets and GDD contain later edits; cite a study’s recorded settings rather than treating the present file as its historical snapshot. This checkout has no committed baseline for replaying each source revision.
- Actual physical dimensions, material choices, fabrication changes, bills of materials, measured teach/match times and photographs of built iterations are not established here. The “physical expression” column is a translation of the documented game rule into its corresponding component.
- No game code, gameplay rules, tabletop draft or STATUS was changed. This revision changes the report and index only and preserves the prior broad collection as an appendix. Local document links and derived arithmetic are checked separately; no gameplay-validation pass is claimed.
