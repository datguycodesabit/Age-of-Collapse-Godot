# Monster values from the user's setup photos

Sources: user-attached IMG_1332.heic and IMG_1333.heic, December 6, 2026.
These replace the previous experimental regular monster tuning.
Only the nine visible HP and face-to-attack rows are adopted.
Fight Energy 2 is an odds-preview selection, not a match-rule change.
Boss values, rewards, quantities and saved explicit settings are preserved.

| Zone | Monster | HP | Attack on rolls 1 / 2 / 3 / 4 / 5 / 6 |
| --- | --- | --- | --- |
| 1 | Cave Goblin | 5 | 0 / 1 / 1 / 1 / 3 / 7 |
| 1 | Fang Bat | 3 | 0 / 1 / 2 / 3 / 5 / 6 |
| 1 | Mossback Ogre | 8 | 0 / 0 / 0 / 1 / 3 / 8 |
| 2 | Ember Orc | 7 | 1 / 2 / 3 / 4 / 6 / 6 |
| 2 | Venom Wyvern | 4 | 1 / 3 / 4 / 5 / 5 / 7 |
| 2 | Crystal Golem | 9 | 0 / 0 / 0 / 4 / 6 / 8 |
| 3 | Ashen Minotaur | 8 | 1 / 3 / 4 / 4 / 6 / 8 |
| 3 | Inferno Dragon | 6 | 2 / 3 / 4 / 5 / 6 / 9 |
| 3 | Obsidian Colossus | 10 | 0 / 0 / 0 / 5 / 8 / 9 |

Reference test checks all nine HP values and 54 attacks, reproduces
every fully visible win-chance percentage at two remaining Energy,
executes committed encounters with the exact face lookup and rewards,
and verifies current/historical/custom save restoration and continuation.
The photos' cropped Zone 1 final odds are not guessed.
The JSON fixture records the transcription and visible odds independently
of the source table.

The full Letter/A4 PDFs remain 41 cards on five pages at 63 x 88 mm.
Builders read source profiles, quantities and reward settings, then reopen
PDFs to verify every copy, HP, reward and six printed attack values.
All ten final pages were rendered with Poppler and visually inspected.
No artwork, deployed service or Python simulator setting was changed.

Final sh tools/validate.sh exited 0: all Godot checks and both Python
packaging tests passed (validation.log). Focused reference-stats.log
reproduces the source photo odds and covers committed combat/rewards,
invalid-command atomicity and deterministic save continuation.
The first focused attempt compared parsed JSON doubles with integer
arrays; the corrected fixture comparison normalizes numeric types.
git diff --check passed. No gameplay milestone or deployment is claimed.
