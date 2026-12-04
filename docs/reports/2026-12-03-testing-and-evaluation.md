# Age of Collapse Testing and Evaluation

Prepared December 3, 2026. These three sections address the 30-point Testing & Evaluation portion of the engineering report. Historical results describe the rules used when those experiments were performed. The December 3 study evaluates the opposed-combat rules on fixed boards with specified automated strategies. Detailed procedures, numerical tables, and evidence locations appear in the [appendix](2026-12-03-testing-and-evaluation-appendix.md).

## Description of All Testing Performed

Testing evaluated whether the cave-expedition design offered worthwhile choices between shallow farming, deeper exploration, equipment purchases, and retreat. The Balance Lab modeled the board, movement costs, decks, combat, shops, banking, and collapse. The Godot prototype provided a playable implementation and a second environment for checking the rules. Automated trials supplied repeatable numerical evidence; they did not measure human enjoyment or teaching time.

Variables were selected from specific design questions. The earlier design discussions requested a winding 6 × 10 board, one crossing between zones, a return journey that consumed movement, rewards for going deeper, equipment that supported different strategies, and an uncertain boss advance. These requirements led to tests of farm and gate positions, travel distance, starting Energy, recurring Energy income, equipment prices and effects, Treasure probabilities and values, enemy HP and attack distributions, boss timing, and retreat policies. The distinction between starting Energy and recurring income mattered because a refill increase benefits every later round, while extra starting Energy provides a single opening advantage. [Appendix A](2026-12-03-testing-and-evaluation-appendix.md#appendix-a-design-questions-and-historical-versions)

Historical testing progressed from an adjacent-tile simulator to the web Balance Lab and then to native Godot matches. Layout studies compared the same seeded scenarios on different boards. Equipment studies removed individual items or changed their prices. Action-value tests replayed a decision against a stated alternative, such as buying Boots versus delaying the purchase. Parameter searches screened alternatives and checked selected candidates with fresh seeds. Fixed-route tests measured the payoff from pursuing a depth; adaptive policies tested whether bots changed their plans. One blind five-seat AI-agent game supplied qualitative strategy observations. It was an agent playtest, not a five-person human study.

The historical experimental program included the following documented samples. They belong to different rule versions and are reported separately rather than combined into one sample:

| Investigation | Recorded sample and method |
| --- | --- |
| Map and retreat pressure | 80 layouts screened, followed by 120 layout/timing combinations; fresh checks with 4,000 simulated players per retreat policy. |
| Equipment prices | 153 price sets screened at 280 players each; original and tuned prices checked with 4,000 players each. |
| Joint gear and encounter tuning | 146 settings screened; confirmation on two maps and two seeds with 1,000 players per strategy, map, and seed. |
| Deck composition | Six configurations × 60 five-seat screening games, followed by four configurations × 100 holdout games: 760 configuration-game runs. |
| Starting Energy | 120 matched games per policy and lineup in the recorded confirmation. |
| Rolled-combat boss | Nine HP/threshold candidates × 400 games, followed by 1,000-game Python and 1,000-game Godot checks. These used the earlier sequential resolver. |
| Initial Python to Godot agreement | Eight complete games, comparing legal actions and resulting state over 1,526 commands with identical supplied random inputs. |

For the new December 3 experiment, **4,800 five-player games were simulated, producing 24,000 player outcomes and 873,162 committed commands**. Eight configurations each received 600 games. Each configuration was tested in two lineups, with two seed blocks of 150 games per lineup: **8 × 2 × 2 × 150 = 4,800**. The first lineup contained one Zone 1 farmer and two entrants at each deeper depth. The second rotated the depth receiving only one entrant; the other two depths received two. Seat positions also rotated. [Appendix B](2026-12-03-testing-and-evaluation-appendix.md#appendix-b-december-study-procedure)

The control used four starting Energy, refill two, a three-Energy entrance Tonic, no deep cache, two-Energy farms, and opposed combat. Seven comparisons changed starting Energy to two, refill to three, removed the Tonic, added a six-gold cache, raised farm cost to three, restored sequential combat, or used the original site layout. All other settings remained fixed within each comparison; the original-layout comparison changed several site positions together. Routes used the existing fixed-depth policies, which react to Energy, carried gold, combat odds, and available sites. These policies did not deliberately purchase gear, although found equipment and consumables could affect play.

The same 300 distinct seed values were reused across configurations and lineups. Consequently, 4,800 describes the number of game executions, not 4,800 independent random seeds. The second seed block repeated the predefined experiment without choosing a winner from the first block. Measurements included qualified score, fractional win share, mining and later banking, Surface qualification, card draws, deck depletion, and boss challenges. A failed qualification scored zero. Tied winners each received 1 divided by the number of winners. Approximate 95% intervals accounted for players sharing a game; paired comparisons also grouped the two lineups sharing a seed. Eight sampled games were rerun and reproduced their recorded route outcomes exactly.

Rule verification was performed separately from balance evaluation. The **157-test Python suite**, **13-test retained board-simulator suite**, and the **full Godot 4.7.2 validator** passed. The validator completed 22 named checks plus two Python packaging tests. Tests cover movement, invalid actions, deterministic replay, combat, phase progression, saving, menus, and online behavior. An additional exact-odds calculation evaluated 90 combat scenarios with four loadouts each, producing 360 victory probabilities without Monte Carlo sampling. [Appendix E](2026-12-03-testing-and-evaluation-appendix.md#appendix-e-verification-and-reproduction)

## Presentation and Discussion of Testing Results

Historical testing showed that route balance depended on several interacting variables. A deck revision reduced the spread between the highest and lowest route means from **11.85 to 5.42 gold**, a **54.3% reduction**. Zone 2 increased from **10.97 to 16.57**, while Zone 3 increased from **6.99 to 11.15**. Zone 1 decreased from **18.84 to 13.49**. This improved the tested alternatives, although Zone 2 became the leading route and the routes had been assigned rather than voluntarily selected.

Starting resources and recurring income produced different effects. In the historical Energy confirmation, increasing starting Energy from two to four raised deep banking after mining from **57% to 64%** in the lone-shallow lineup and **52% to 63%** with rotating route counts. An earlier refill trial increased Zone 1 mean score from **3.35 to 8.18**, while Zone 3 fell from **5.92 to 3.17**. That result supported retaining refill two rather than providing additional income every round.

The December 3 results demonstrate that the present opposed-combat configuration needs further balance work. Table 1 shows 300 games per condition in the lone-shallow lineup; the complete second-lineup results are in Appendix C.

**Table 1. Mean qualified score under controlled route assignments**

| Configuration | Zone 1 gold | Zone 2 gold | Zone 3 gold | Zone 3 mined then banked later |
| --- | ---: | ---: | ---: | ---: |
| Current opposed control | 26.71 | 15.48 | 9.01 | 76.7% |
| Start with two Energy | 24.47 | 13.86 | 8.79 | 73.7% |
| Refill three Energy | 35.77 | 22.99 | 9.92 | 82.0% |
| Remove entrance Tonic | 26.66 | 15.09 | 8.51 | 70.8% |
| Add six-gold cache | 26.56 | 14.63 | 7.14 | 45.7% |
| Farm costs three Energy | 19.12 | 14.10 | 9.17 | 77.7% |
| Sequential combat only | 23.34 | 9.81 | 3.54 | 24.5% |
| Original site layout | 21.33 | 15.12 | 10.48 | 85.5% |

The control’s Zone 1 mean was **26.71 gold**, with an approximate 95% interval of **25.63–27.79**, versus **15.48 [14.74–16.22]** for Zone 2 and **9.01 [8.48–9.54]** for Zone 3. The mean-score spread was **17.70 gold**. The single shallow seat received **64.5%** fractional win share, compared with **16.3% per Zone 2 seat** and **1.4% per Zone 3 seat**. With rotating route counts, the route means were **18.37, 15.22, and 9.69**, and per-seat win shares were **35.8%, 19.2%, and 5.0%**. Shallow farming led in both lineups and both seed blocks. Thus, the finding extends beyond one seat allocation, but still applies to these specified policies and fixed board.

Additional refill mainly benefited nearer routes. Averaging paired effects equally across the two lineups, refill three added **7.22 gold to Zone 1 [6.21–8.23]**, **6.54 to Zone 2 [5.77–7.31]**, and **1.34 to Zone 3 [0.76–1.92]**. Increasing farm cost reduced the shallow mean by **6.22 [5.62–6.82]**, but also reduced the deep mean by **0.65 [0.20–1.10]**. These comparisons identify useful balancing levers without establishing a final replacement setting. [Appendix D](2026-12-03-testing-and-evaluation-appendix.md#appendix-d-paired-effects-and-combat-odds)

The cache result illustrates why a larger printed reward does not guarantee a larger final score. Historically, adding a cache raised deep mean score from **11.38 to 15.08** in one older five-seat study. In the new study, adding the cache reduced deep mean score by **2.50 gold [2.02–2.97]** across the two lineups. Deep mining participation fell from **100% to 50%** in the lone-shallow lineup and **100% to 40%** with rotating route counts. The policy checks combat risk when carrying gold but permits a risky draw when its hand is empty. Receiving cache gold can therefore cause it to avoid subsequent mining. In a matched diagnostic game, a deep seat banked **nine gold without the cache** and **six with it**, collecting the cache but drawing no Zone 3 cards. This establishes a policy interaction; it does not establish that human players would react in the same way.

Combat also requires recalibration after the rule change. Under sequential combat, exact Zone 3 Striker victory chances at two Energy were **15.2% without gear, 55.6% with a Sword, and 69.7% with a Shield**. With opposed combat they became **12.4%, 85.4%, and 23.6%**, respectively. Thus the Sword exceeded the Shield by **61.8 percentage points**, reversing the earlier intended Shield advantage against high-attack enemies. These are mathematical probabilities for a specified fight, not observed match win rates. They show why historical gear calibration cannot validate the current resolver.

Survival alone concealed the incentive imbalance. In the opposed control, **2,957 of 3,000 seats qualified on Surface: 98.6%**. Yet deep seats rarely won. Average cards drawn per game in the lone-shallow control were **19.03, 14.20, and 3.98** across the three zones. **No deck emptied in any of the 4,800 study games.** There were **zero boss attempts** under these fixed policies, so this experiment cannot estimate a prepared boss hunter’s success rate. Historical adaptive-policy validations recorded **63 boss kills in 1,000 Python games** and **54 in 1,000 Godot games**, but used sequential combat and different policies.

Timing was estimated from action counts, not measured at a table. The new control’s estimated mean match durations were **42.41 and 41.87 minutes** for the two lineups, using assumed seconds for planning, movement, cards, and combat. Setup and teaching were excluded. Human trials remain necessary to verify the 60-minute match and 15-minute teaching targets, strategic diversity, and whether players understand the consequences of carrying gold, purchasing gear, and delaying retreat.

## Description of Design Changes Made in Response to Testing

Testing led to changes in the board, rulebook values, cards, and experimental methods. The following revisions are documented in the design history; proposed responses to the new results are distinguished afterward. [Appendix F](2026-12-03-testing-and-evaluation-appendix.md#appendix-f-design-changes-and-evidence)

| Tested problem | Design response | Numerical evidence and interpretation |
| --- | --- | --- |
| Deep routes struggled to return profitably. | Increased starting Energy from two to four while retaining refill two. | Historical deep banking improved by seven and 11 percentage points in the two fixed lineups. The new study also found a deep-score advantage from four starting Energy. |
| Early deck values favored one route too strongly. | Revised zone-specific Treasure counts and values. | Historical route-mean spread fell 54.3%. Current decks contain 15, 23, and 28 Treasure cards out of 50, with values 4–5, 3–6, and 8–12 gold. |
| Travel and farming opportunities depended on site placement. | Selected a fixed layout with the shallow farm at A3 and middle farm at F5, keeping the deep farm at F10 and the gates fixed. | Selected farm distances were two, nine, and 24 walking squares from Surface. The new original-layout comparison increased deep mean by 1.21 gold while decreasing shallow mean by 4.10; the layout decision therefore merits renewed testing. |
| Deep combat consumed the exploration budget. | Introduced a once-per-player entrance Tonic; reduced attack in the earlier legacy model. | In the legacy 600-player-per-condition test, banked treasure was 8.51 under old rules, 8.81 with lower attack alone, 8.86 with Tonic alone, and 9.20 with both. The new opposed study found removing the Tonic reduced deep score by 1.33 gold. |
| Equipment could improve safety while lowering profit. | Tested cheaper prices and field purchases; later adopted exact gold-value payment with change. | Historical opening Shield purchases reduced shallow mean score from 18.15 to 15.17. Current starter Sword/Shield prices are one gold each and Boots two. Price units changed, so those prices cannot be substituted into the old study. |
| Fixed enemy damage gave limited equipment differentiation. | Added Striker, Balanced, and Tank profiles with six-face attack tables; calibrated a 32-HP boss with a 35-gold hoard. | Sequential-combat validation produced boss kills in 6.3% of Python games and 5.4% of native games, within the historical 5–8% target. |
| Perfect retreat timing weakened uncertainty. | Used boss thresholds of 5+, 4+, 3+, and 2+ in Rounds 12–15. | Advance probability rises from 33.3% to 83.3%. Without an earlier boss kill, the mathematical probability of at least three advances is 43.52%; that is entrance sealing probability, not player mortality. |

Testing also prevented unsuitable revisions. An off-lane shallow farm with three starting Energy reduced the lone farmer’s fractional win share to **1.7%** in a historical holdout and was rejected. A much earlier, weaker boss produced **24 kills in 100 games**, but only **49% Surface finishes**, compared with **99%** in the ordinary combat preset; that entire configuration was not an adequate solution. The six-gold cache remained absent from the selected no-cache preset even though it increased deep payoff in one historical experiment.

The December 3 findings support another design iteration. The next controlled candidates should reduce shallow farming returns, test site placement against deeper banking, and recalibrate Sword and Shield against the opposed resolver. Cache tests should include policies that can reconsider how to use the reward, followed by human decisions. Prepared boss-hunter policies should be tested separately because the current fixed routes never attempted the fight. These are recommended changes for subsequent testing; **this study changed no gameplay defaults**. A final revision should be selected only after fresh-seed checks and human playtests show that it improves the intended tradeoffs.
