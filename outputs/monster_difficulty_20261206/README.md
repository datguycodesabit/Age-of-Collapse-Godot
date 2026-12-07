# Harder local monsters and revised print deck

December 6, 2026. User explicitly requested printed cards plus local Godot
defaults, then slightly lower health. Python lab, existing saved matches
and deployed services retain their recorded tuning.

Every regular attack face increases by +2/+3/+4 across Zones 1/2/3;
regular HP decreases by one. Boss attack center increases from 4 to 8
(5/5/6/8/11/13) and HP decreases from 32 to 28. Rewards remain unchanged.
These are opposed attack totals, not guaranteed damage.

| Zone | Monster | HP | Attack on die 1 / 2 / 3 / 4 / 5 / 6 | Victory reward | Exact victory chance |
| --- | --- | --- | --- | --- | --- |
| 1 | Cave Goblin | 8 | 2 / 3 / 3 / 3 / 5 / 7 | 1 carried gold | 87.00% |
| 1 | Fang Bat | 6 | 3 / 3 / 4 / 4 / 5 / 6 | 1 carried gold | 88.15% |
| 1 | Mossback Ogre | 12 | 2 / 2 / 2 / 2 / 3 / 6 | 1 carried gold | 98.94% |
| 2 | Ember Orc | 8 | 3 / 3 / 4 / 7 / 7 / 9 | 2 carried gold | 73.77% |
| 2 | Venom Wyvern | 7 | 3 / 4 / 6 / 6 / 7 / 9 | 2 carried gold | 62.98% |
| 2 | Crystal Golem | 11 | 3 / 3 / 4 / 4 / 4 / 9 | 2 carried gold | 89.18% |
| 3 | Ashen Minotaur | 9 | 4 / 4 / 5 / 9 / 10 / 12 | 3 carried gold | 59.37% |
| 3 | Inferno Dragon | 8 | 4 / 4 / 8 / 9 / 9 / 12 | 3 carried gold | 47.59% |
| 3 | Obsidian Colossus | 11 | 4 / 4 / 4 / 5 / 10 / 11 | 3 carried gold | 83.97% |

Regular chances use six Energy remaining at the start of combat,
same-zone Sword and Shield, and no Bow or Grenade. At nine Energy with
Sword 3, Shield 3 and Bow, the revised boss's exact win chance is
25.39%, versus 99.96% for the historical 32-HP boss and old attack faces.
These are single-fight probabilities, not a human or full-match balance claim.
See exact_odds.json and harder-monsters.log.

The Letter and A4 full print sets each contain five pages with 41 cards:
10/13/17 regular monsters by zone plus one boss. Cards are 63 x 88 mm,
have crop marks and a 50 mm calibration guide. Print all five pages once
at Actual Size / 100%. Normal cards label carried-gold rewards; the boss
labels its 35-gold banked reward. Card exports live in
../../output/pdf/monster_cards/ and ../../output/pdf/boss_card/.

build_full_decks.py reopens each final PDF and verifies every copy,
paper size, reward label and six printed attack values, including the
boss. Final sheets were rendered with Poppler and reviewed visually.
New blocky boss art used the project's model renders as style references
with the built-in image tool; prompt and untouched generated source are
preserved next to the print builders. No in-game art replacement.

Compatibility: retain historical profile tables, boss attack center 4 and
HP 32 as restore fallbacks; explicit saved/custom settings override them.
Saved deck order, RNG and accepted-command continuation are verified.
Legacy probability fixtures now explicitly use legacy profiles. Favorable
bot-personality fixtures pin historical strength; a separate assertion
checks that Boss Hunter refuses the harder boss below its win threshold.
The click-wiring test uses a deliberately easy custom boss so its outcome
is independent of balance.

Godot no longer follows the packaged installer's /Applications symlink
during validation: builds/.gdignore excludes generated build artifacts.
Print outputs and temporary render folders also have .gdignore markers.
No new game runtime dependency, save version change, deployment or service
restart occurred.

Final validation: sh tools/validate.sh exited 0; all Godot checks and both
Python packaging tests passed. See validation.log. Focused logs also cover
harder combat, equipment, online playback and rendering. Print verification
passed and git diff --check reported no whitespace errors.
