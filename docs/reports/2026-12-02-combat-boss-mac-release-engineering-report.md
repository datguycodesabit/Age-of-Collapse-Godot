# Age of Collapse combat, boss advance, and Mac packaging

Engineering handoff for December 2, 2026

## 1. Executive overview

This chat started with a design problem in the Python Balance Lab. Players needed to fight one another, and the final boss had to close the cave on a schedule that gave players enough information to estimate retreat risk without knowing the next advance. The work progressed from adjacent duels and a moving boss to three gear-sensitive monster types and die-driven counterattacks. It then brought those rules into the native Godot game, transferred the Python changes into the standalone Balance Lab GitHub checkout, and built a universal macOS installer.

The November 24 deliverables were implemented and validated. The rolled-counter playtest reached the requested 5–8% boss-kill range in Godot and Python bot studies. Those measurements describe historical presets and policies. The main project now uses opposed combat and newer bot, board, and presentation behavior. The November installer is a verified snapshot of the standalone Python build at commit `2bbfecb`.

## 2. Scope and source coverage

The source chat is **Design player combat and boss advance**, Codex thread `01a20f8a-965f-7b93-b0c1-c5237f4d61ea`. Its retrievable history contains seven work turns on November 24, 2026, and the December 2 handoff request. The thread listing identifies the chat by the original Python combat question. The report used the supplied conversation, retrieved thread turns, and older item pages for the two implementation turns that exceeded the first-page limit. Some tool outputs were truncated, and the desktop tool does not guarantee access to every original tool artifact. Missing raw logs and screenshots are called out below.

The handoff also inspected the current checkout, standalone Git refs, report guidance, the GDD, architecture, status, decision record, implementation plan, and combat source and version identifiers. Before this chat, the project already had the Python Dice balance lab, fixed-counter monster fights, a 6×10 no-cache layout, seeded decks, Godot Dice Expedition, and a separate Mac launcher and packaging flow. Subsequent opposed combat, bot personalities, seeded site layouts, online multiplayer, and browser deployments are documented project context. They were not deliveries of this chat.

## 3. Requirements and constraints

| Source | Requirement or decision |
| --- | --- |
| User request | Add Python PvP and make the boss advance probabilistic so retreat can be planned around odds. |
| User selections | Full duels with the whole carried hand transferred and banked gold safe. Make the boss fightable, with a large reward and immediate match end when defeated. Scoring, including ties, still decides the winner. The boss heals between fights. |
| Confirmed implementation plan | The boss occupies a passable gate on the threatened zone’s side, moves toward Surface after closing a zone, and preserves existing forced ejection and final-seal consequences. |
| Later user correction | Give monsters high-attack, high-HP, and balanced profiles. Roll enemy and boss attacks. Use typical post-mining Energy plus a small reserve for calibration. Gear may change, with the same values in PvP. Prepared bots may detour for the boss. |
| Playtest goals | Against a same-zone Striker, aim near 20% barehanded, 50% Sword-only, and 75% Shield-only. Boss victory should be an outside shot in roughly 5–8% of standard matches. These are test targets, with preset values subject to tuning. |
| Delivery boundary | Port the design into Godot. Transfer only Python Balance Lab code into the existing public repository. Package the updated Mac app. |
| Project constraints | Typed GDScript on Godot 4.7.2, simulation-owned state, validated and revisioned commands, seeded RNG, preserved old save rules, and the versioned GDD as the requirements authority. |

## 4. Work completed

### Python duels and boss front

`outputs/local_web_simulator/agent_match.py` owns turn progression and authorizes `AttackPlayer` and `AttackBoss`. `dice_rules.py` resolves the combat. The original duel cost was 1 Energy with positive Energy required afterward. The target had to be adjacent, alive, and in the same underground zone with positive Energy. The historical duel alternated strikes starting with the challenger. A successful strike dealt at least 1 Energy after Shield block. The loser transferred all carried Treasure, took a knockback, and forfeited any remaining turn that round.

`model.py` computes the moving front. The boss is present in Zone 3 at the start of Round 12. The shared round-end d6 needs **5+, 4+, 3+, then 2+** in rounds 12–15. The rule is equivalent to round + d6 ≥ 17 over that window. Custom arrivals shift the schedule, and it caps at 5/6 thereafter. A success closes one zone and moves the gate marker. With no boss kill, the default roll schedule produces a 47/108 chance of three closures by Round 15.

A boss challenge costs 1 Energy and starts from the marker or an adjacent square in its zone. Each attempt starts at full boss HP. A kill banks the 35-gold hoard immediately, qualifies the challenger from underground, and ends the match before any further turn or collapse roll. Living Surface players also qualify and can outscore or tie the boss killer. Other carried gold still has to reach the bank to count.

### Rolled monster attacks and loadouts

`enemy_profiles.py` defines nine profiles and exact fight odds. Existing Monster slots were split as evenly as possible among Balanced, Striker, and Tank, assigning remainders to Balanced first and then Striker. HP and six damage values are editable for each profile. Stable card slots determine archetypes while preserving shared deck sizes and the non-Monster deal. The historical player-first resolver rolled an enemy counter only after a surviving foe. Sword adds 2/3/4 damage and the rolled preset’s Shield blocks 2/3/5, also in duels. Bow and Grenade retain their existing roles.

The final Python preset selected **32 boss HP** and damage faces **1/1/2/4/7/9**, averaging 4 raw damage. It used a **55%** minimum estimated bot win chance for a challenge. Bots could save Energy, arm a held Grenade, or detour using public information and their own inventory. The browser exposed the editable profiles, odds at 1/2/4/6/8 Energy, and dice and damage details in replay. The fixed-counter preset remained available. The packaged endpoints are `GET /api/combat-preset` and `GET /api/rolled-combat-preset`.

| Zone | Striker no gear | Zone-level Sword | Zone-level Shield |
| --- | ---: | ---: | ---: |
| 1 | 19.4% | 54.6% | 74.9% |
| 2 | 17.7% | 55.6% | 70.8% |
| 3 | 15.2% | 55.6% | 69.7% |

These are exact single-fight results at 2 Energy after paying to mine, with no items. That benchmark was one above the post-cost median observed across 120 earlier bot matches. At the same benchmark, Sword-only led Shield-only against Tanks by 10–13 points. Single-gear rates against Balanced monsters were within 8 points.

### Native Godot port

The chat ported the fixed layout and combat behavior into the existing Godot Dice Expedition entry points. Key files are `game/simulation/dice_expedition_match.gd`, `dice_enemy_combat.gd`, `dice_expedition_rules.gd`, and `dice_expedition_settings.gd`. New solo and pass-and-play matches enabled rolled enemies and duels. `game/presentation/dice_expedition_setup.gd` exposes editable profiles and exact odds via **Setup & Balance → Enemies**. The screen and view displayed duel and boss actions, dice feedback, the boss’s gate, next-roll odds, and final standings. The study report gained boss attempts, boss kills, and duels.

The native policy received a **40%** boss challenge threshold after initial runs found that native movement and preparation produced a different frequency from Python. Bots considered detours when sufficiently equipped and banking would leave them at or below the current leader. A legal, favorable challenge in range was also an option when the hoard could put the actor in contention.

### Standalone checkout and Mac installer

The user chose the public Python-only destination over a combined game repository or a new private one. The chat copied the Python source, static assets, presets, tests, and calibration runner into the existing flat macOS checkout at `../Age of Collapse Balance Lab`. The package script retained that checkout’s paths and now bundles both combat presets. Local blind-playtest data and lockfiles were omitted. Commit `2bbfecb` contains the update.

The universal Mac disk image was built from that commit. Its bundle contains an arm64/x86_64 Swift launcher, architecture-matched CPython 3.13.12 runtimes, the Python simulator and web assets, both combat presets, and third-party licenses. The disc contains an Applications shortcut. The launcher's child server listens on a private loopback port and ties its lifetime to the parent process.

## 5. Architecture, interfaces, and compatibility

- **Command boundary.** The simulation owns dice, deck order, inventory, turn forfeiture, boss closures, and final scoring. Godot validates `submit({actor, revision, action})` against `legal_actions(actor)`, then returns ordered events for `attack_player` or `attack_boss`. Python uses the same authority split with its own command names. Invalid actions leave all streams, resources, and revision intact.
- **RNG and persistence.** Decks, encounters, boss movement, boss combat, and duels are seeded. A boss kill avoids consuming a future advance roll. Python journal version 4 introduced the earlier combat switch and version 5 stored rolled profiles. Godot native version 3 stored the profiles and extra combat streams. Match journals replay validated commands and reproduce the remaining deck and RNG state. Current source versions are Python 6 and Godot 4, with legacy paths retaining historical combat rules. The native and Python runtimes use separate formats and random generators.
- **Odds and presentation.** Exact odds use the same damage tables and gear as their corresponding simulation. The UI reads snapshots and events, while bots use legal actions, public state, and their own hand. Native animation can snap to the committed result. The earlier Python duel estimate assumed zero extra damage from an opponent’s unseen Bow or Grenade.
- **Later rule change.** Current project documents and source show an opposed exchange default. Both sides roll, ties deal zero, and only the losing side takes the difference after applicable Shield block, with a one-damage minimum on a non-tie. This supersedes the shipped November player-first rules for current main-project development. A replay using older rules is expected to differ from a new match.

## 6. Decisions and alternatives

The front advances by whole zones through gates to preserve traversable routes and reuse existing collapse logic. A finer row-by-row front was considered but not selected. Uncertain advance timing comes from escalating per-round odds. A boss victory ends play immediately, with final ranking by banked gold rather than an automatic challenger win.

The first fixed-counter PvP/boss integration exercised the mechanics but default bots took no boss fights in the 100-game sample. Simply making the boss earlier and weaker increased participation at the cost of many more collapse deaths. The rolled version used a prepared gear and Energy budget plus a selective bot policy, then tested boss HP and challenge thresholds. The separately tuned native policy preserved the player-facing boss stats while adjusting the decision to fight.

## 7. Verification and evidence

| Check | November 24 evidence |
| --- | --- |
| First Python combat preset | 140 localhost tests, 13 historical Tk tests, JavaScript syntax check, and Godot validator passed. Browser replay showed gate movement and duels. With 100 matched five-seat games at seed 20261124, the preset logged 875 duels, 0 boss attempts, and 99.0% Surface finishes. The earlier/weaker stress case logged 25 attempts and 24 kills. |
| Rolled Python preset | 148 localhost tests, 13 Tk tests, JavaScript syntax check, and Godot validator passed. Browser checks covered profile controls, exact odds, and both dice in replay. The training grid used 400 matched games for each of nine HP/threshold combinations. In 1,000 fresh five-seat games starting from seed 20271124, bots made 84 challenges and won 63 (6.3% of games). Surface finishes fell from 98.96% in the fixed-counter comparison to 93.18% in the rolled preset. This was a whole-preset comparison including policy changes. |
| Native port | `sh tools/validate.sh` passed. Tests covered rejection atomicity, dice, Shield block, missed counters on a killing blow, duel transfer and forfeiture, boss healing and gate movement, early scoring, editable profiles, and save compatibility. Captures at 1152×720 and 1920×1080 were reviewed. A fresh 1,000-game native study starting at seed 20301124, stride 104729, logged 103 challenges, 54 kills (5.4%), 9,467 duels, and 4,679 of 5,000 seats finishing on Surface. |
| Standalone Git port | All 148 tests passed in the destination checkout, with JavaScript and packaging shell syntax checks. Terminal HTTPS dry-run failed because the terminal had no GitHub credentials. GitHub Desktop showed the local commit and a pending push. |
| Disk image | Read-only mount, strict code-signature verification, architecture inspection for the executable and both runtimes, Applications link, and an Apple Silicon smoke test passed. The mounted bundled server loaded both combat presets and completed a rolled-combat simulation with 45 odds rows. An Intel launch and Apple notarization were not verified. |

**Checks while writing this report.** Reviewed current source and documentation, read local Git status and refs, and recalculated the DMG SHA-256. The checksum matched the historical build output. No test suite or installer smoke test was rerun for the handoff. Temporary calibration files such as `/tmp/aoc-native-combat-heldout40.log` and `/tmp/aoc-enemy-calibration.jsonl` were not found at the original paths. Older capture and validator paths should be treated as temporary unless recovered.

## 8. Current state and delivery

- The main Godot checkout contains the current implementation but reports an unborn `main` with untracked project files. Local source presence is not evidence of a Godot commit from this chat.
- The standalone checkout was clean on `main` at `2bbfecb` during this report. Its local `origin/main` tracking ref is `0db9b4b` (**Add bot personalities and adjustable lookahead**, November 25), one commit ahead and descended from `2bbfecb`. Thus the prior “ready to push” state is historical. The tracking ref was inspected locally without a fresh network fetch.
- The [Mac disk image](../../builds/balance-lab-macos-2bbfecb/Age-of-Collapse-Balance-Lab-macOS.dmg) remains available locally at 44 MB. SHA-256 is `c0c6c5c8754691b0c4c141a68f0819c6d8384b74f9b10f87cb62be563d22d6cf`. It is ad hoc signed. This chat did not publish a GitHub Release, deploy a web service, or install the DMG over an existing app. Later deployment entries in STATUS belong to other work.

## 9. Known limitations and remaining work

- The old 5–8% target was met by the measured bot configurations. It needs a new measurement for opposed combat, newer policies and maps, and different human play.
- The age of the Mac package matters. Commit `2bbfecb` predates the observed standalone tracking ref and the main project's newer combat behavior. Rebuilding without choosing a source revision risks claiming features absent from the bundle.
- Terminal HTTPS authentication failed in the historical check. GitHub Desktop had the checkout registered. Verify authentication for the intended push route before relying on it.
- Universal Mach-O inspection confirms both architectures are present. Only the Apple Silicon bundled runtime ran in this chat. Signing with Developer ID and notarization would be separate release work if required.

## 10. Engineer continuation guide

1. Identify the target first. Use the main Godot checkout for native and web game changes. Use the standalone checkout for the Mac Python simulator and its public repository.
2. Read the [current GDD](../GDD.md) and [architecture](../ARCHITECTURE.md). Confirm the active combat switch and save version before adjusting odds, bots, or replay. Resolve any cross-repo rule differences explicitly.
3. In the Python checkout run `python3 -B -m unittest discover -q`, then `node --check static/app.js`. To reproduce the old calibration, use the historical standalone source and run `python3 tune_enemy_combat.py`. With a newer source, label the rules and seed series as a fresh run. Record loadout odds, boss attempts and kills, Surface finishes, and any regressions in replay and saved matches.
4. In the Godot checkout run `sh tools/validate.sh` and spot-check the Enemies editor, accepted combat events, boss marker, and immediate final standings in a desktop window. Require deterministic save replay and rejected commands that consume no Energy or dice.
5. For a new Mac build, confirm the standalone commit and remote status first. Run `sh tools/package_balance_lab_macos.sh <fresh-output-directory>` there. Verify the DMG checksum and signature, confirm both slices and bundled presets, and start a local simulation from the mounted package. Record the commit, tested architecture, and signing/notarization status. Publishing a release remains a separate action.

## 11. Evidence index

| Reference | Use |
| --- | --- |
| [STATUS](../STATUS.md) | Historical Python/native calibration and validation, plus later project-wide changes and deployments. Search the November 24 combat headings. |
| [GDD](../GDD.md), [architecture](../ARCHITECTURE.md), [decisions](../DECISIONS.md) | Current rules, command and persistence contracts, and rationale. |
| [Python match](../../outputs/local_web_simulator/agent_match.py), [odds and profiles](../../outputs/local_web_simulator/enemy_profiles.py), [combat resolver](../../outputs/local_web_simulator/dice_rules.py) | Current simulator entry points, which contain subsequent changes. |
| [Godot match](../../game/simulation/dice_expedition_match.gd), [enemy combat](../../game/simulation/dice_enemy_combat.gd), [regression tests](../../tests/test_dice_expedition.gd) | Native simulation, compatibility paths, and verification. |
| [Standalone repository](https://github.com/datguycodesabit/Age-of-Collapse-Balance-Lab), [commit 2bbfecb](https://github.com/datguycodesabit/Age-of-Collapse-Balance-Lab/commit/2bbfecb) | Python-only release source. The remote-tracking observation came from the local checkout. |
| [Mac installer](../../builds/balance-lab-macos-2bbfecb/Age-of-Collapse-Balance-Lab-macOS.dmg) | Verified local artifact. The builds directory is ignored by Git. |
