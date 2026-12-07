Age of Collapse - revised full monster set - December 6, 2026
Print all FIVE pages of monster_decks_full_letter.pdf or
monster_decks_full_a4.pdf ONCE at 100% / Actual Size, with Fit/Shrink off.
63 x 88 mm finished cards; cut at the crop marks.
Check the 50 mm guide before cutting.

41 cards: 40 regular monsters plus ONE final boss on the last sheet.
Zone 1: Cave Goblin x4, Fang Bat x3, Mossback Ogre x3 (10).
Zone 2: Ember Orc x5, Venom Wyvern x4, Crystal Golem x4 (13).
Zone 3: Ashen Minotaur x6, Inferno Dragon x6, Obsidian Colossus x5 (17).
Sort cut monsters by the printed zone label.
Treasure, items and empty encounters are not included.

Regular monster HP and attacks exactly match the user's setup photos
IMG_1332.heic and IMG_1333.heic. These replace the earlier additive attack
and HP experiment. Current values are documented in docs/GDD.md and
tests/fixtures/monster_reference_20261206.json.
Boss remains 28 HP with attacks 5/5/6/8/11/13.
Values are attack totals for opposed combat, not automatic damage;
compare totals and apply the existing Shield rule.
Card labels read Bounty: 1/2/3 Gold by zone. These remain carried gold. The boss banks 35 gold and
ends the match. Defeat awards no gold.
New LOCAL Godot matches use these values; saved explicit settings retain
their values. Deployed services and the Python lab were not updated.

build_full_decks.py reads the actual default quantities and profile cycle,
current default HP/faces, Rules.BOUNTY and boss settings from source.
It rebuilds the one-of-each samples and standalone boss PDFs as well.
Checks reopen PDFs and verify each name, copy count, reward and exact
six printed attack values, including the boss; plus page size/count.
Final PDFs rendered with Poppler and all ten full-deck pages inspected.

sprites/ contains original Godot model renders (transparent PNGs).
The boss uses new built-in AI image generation with these as style
references; see ../boss_card/boss_art_blocky.png and art_prompt_blocky.txt.
The earlier detailed fantasy boss artwork is retained as a previous source.
All card text, borders and stats remain editable in the Python builders.
Dependencies are local artifact tools (ReportLab, Pillow, pypdf, Poppler),
not game runtime dependencies.
