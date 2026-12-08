# Age of Collapse — Game Design Document v0.1

Status: first-pass design baseline, not a balanced or approved numerical ruleset.
Source: [supplied design history](reference/design-history.txt), received November 11, 2026.

The attachment includes answers 16–19 and a retrospective synthesis of earlier answers. The original questions 1–15 and full rating sheet are absent. Requirements attributed to those earlier answers below come from that synthesis; independent verification of every original answer is not possible from this record. Historical claims of saved Notion pages or working software have not been verified.

## Premise and digital direction

Small civilizations rebuild among the remnants of a collapsing world. Expansion provides resources, research improves survival, and armies contest valuable territory. A neutral civilization advances on its own schedule while long seasons change the economy. Difficult early objectives can end the game; otherwise a warned catastrophe determines who survives to final scoring.

The user wants an actual 3D game with TABS-like artwork. Proposed implementation: turn-based strategy, original low-poly models, exaggerated characters, miniature settlements, readable colors, orbit/zoom camera, and seasonal visual changes. Dice determine combat; animation presents the result. Physics battles are not part of the initial implementation.

Targets inherited from the concept: 2–4 civilizations, a 60-minute match and 15-minute teaching/onboarding ceiling. These are untested targets. Begin with local test controls for two civilizations; add a basic computer opponent later. Local testing is an implementation sequence, not a change to eventual single-player ambitions.

## Current Dice Expedition in Godot

Godot offers five-seat pass-and-play and solo against four bots from the
[Python viewer’s five-seat no-cache preset](../outputs/local_web_simulator/playtests/deep_upside_no_cache.json).
New Godot matches generate the mines, farms, and underground shop locations
on the 6×10 board from the match seed. The Surface Exit and shop and all
three gate columns stay fixed. Each zone rolls two, three, or four mines
with 50%, 35%, or 15% probability and one or two farms with 75% or 25%
probability. Each underground zone has one shop. Gate tiles remain open.
Zone 1 has a farm within two walking steps of the Exit. Each deeper zone
has a farm within four steps of its entrance.
New matches use opposed combat with the rolled combat playtest profiles.
Dice Expedition uses original, voxel-style 3D miniatures and modular
dungeon masonry inspired by [Monogon Isometric Dungeon Crawler](https://maxparata.itch.io/monogon-isometricdungeon).
Prospectors have colored coats, different headwear, and seat numbers.
Regular monsters have nine cosmetic identities, in existing Balanced/Striker/Tank
profile order: Zone 1 has Cave Goblin, Fang Bat, and Mossback Ogre; Zone 2 has
Ember Orc, Venom Wyvern, and Crystal Golem; Zone 3 has Ashen Minotaur,
Inferno Dragon, and Obsidian Colossus. Original voxel miniatures give them
recognizable ears, fangs, tusks, wings, horns, armor, or stone plates.
Draw feedback, combat portraits, event logs, and enemy setup use these names.
This changes no HP, die values, rewards, encounter odds, or boss behavior.
Ore carts, mushroom beds, trading stalls, forges, the bank chest, and lit
gates mark sites. A mossy Surface path gives way to warm sandstone,
blue-green slate, and violet basalt. Staggered, beveled pavers sit over
masonry courses and exposed rock ledges. Mines have stepped quarry bowls
with ore at the floor, and lanterns illuminate the gates through the zone
walls. The menus, setup, HUD, and card feedback use stone panels, copper
trim, and original pixel icons. The live HUD groups available actions into
color-coded exploration, equipment, trade, and combat slots. The slots wrap
as needed and keep Energy, draw counts, prices, and End Turn visible.
Movement and other targeted actions use highlighted board tiles.
The bottle bar retains cards for owned equipment and consumables, including
unavailable items. Duplicate items show a quantity. Purchased Sword, Shield,
and Boots activate immediately and remain visible as equipped. Passive items
and active potion effects show their benefit. Players choose when to use
consumables during their own turn, subject to existing costs, locations, and
legal targets. Teleport and theft cards select a player before any destination
selection. Thief’s Tools instead enters a cancellable board selection: click a
highlighted player or their named action to steal one random carried Treasure.
The target must be another living player in the same underground zone with a
nonempty carried hand; banked gold cannot be stolen. Clicking a player miniature
or their highlighted tile also starts a legal duel; clicking the boss starts a
legal boss challenge. Online players see their own cards while waiting, with use disabled.
Pass-and-play handoffs hide the previous player's private equipment.
Everyone starts at the shared Surface Exit with 4 Energy. Later rounds add
2 Energy up to 10. A Move costs 1 Energy; players choose a destination one or two squares away,
up to four with Boots and twice that range while Speed Potion is active. Pawns can
pass through occupied squares. Only the Exit can hold more than one pawn.

Regular mines cost 1 Energy for one card and farms cost 2 for two. Each
player can use each site once per round. Moving reveals no cards. Three
shared 50-card decks supply the encounters and never refill. Zones 1–3
have 15, 23 and 28 Treasure cards worth 4–5, 3–6 and 8–12 gold,
respectively. The deeper entrance grants
one Energy Tonic per player. There is no deep cache. Gear starts empty.
Starter Sword and Shield cost one gold at shops, Boots cost two on Surface,
and blacksmith upgrades cost two gold up to the shop’s zone level. Shops
spend exact value from carried cards first, then banked cards, keeping
change on the card. The Exit banks carried gold on arrival and play continues.

New Godot matches and current Python lab presets use Sword bonuses of +1/+2/+3 at levels 1/2/3 (revised
December 6, 2026). Saved matches retain their recorded bonuses. This tuning
reduces Sword protection in opposed rolls so reserving Energy matters more;
human balance validation remains outstanding. Archived study settings and the sequential-combat calibration below record
their original values.

December 6, 2026: the user supplied two setup photos (IMG_1332 and
IMG_1333) and requested their regular monster stats. These exact values
supersede the earlier +2/+3/+4-face and one-HP-reduction experiment for
new local Godot matches and printed cards:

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

The photos do not specify boss stats, rewards or deck quantities.
Keep the boss at 28 HP with attack values 5/5/6/8/11/13 and a 35-gold
banked hoard. Regular victories award 1/2/3 carried gold by zone; monster
counts stay 10/13/17. The Fight Energy 2 shown in the photos is an odds
preview, not a change to starting Energy or mining costs.
Saved explicit profiles and boss strength retain their values; missing
historical settings restore the original tables, boss center 4 and HP 32.
The Python lab retains its previous tuning. On December 8, 2026, the
multiplayer server was updated to these current Godot defaults; new online
rooms use the photographed profiles and current boss values.
Human and full-match balance validation of the reference values remains open.

Monster, boss, and duel exchanges use opposed rolls. Both sides roll
one d6 per exchange. A monster uses the combat value on its rolled face.
Prospectors add Sword (1/2/3), Bow (1), and any armed Grenade (4 for the
first exchange). The higher total deals the difference to the loser.
The combat animation highlights each die's upward face and shows its value
before applying bonuses or converting a monster's roll to its attack value.
The loser's Shield absorbs up to 2/3/5 of that difference, with one
damage minimum on a non-tie. Equal totals deal zero damage. Only the
losing side can lose HP or Energy in an exchange.

Reaching zero Energy from a hit drops the carried hand, pushes the player
back one zone, and ends the turn. A knockdown interrupts the rest of a
draw batch. Players can spend 1 Energy to duel an adjacent player in the
same underground zone. The winner takes the loser's carried Treasure.
The loser is pushed back and forfeits any remaining turn that round.

The boss appears at the Zone 3 gate at the start of Round 12. One d6 after
the last turn of each round closes the threatened zone and moves the boss
to the next gate. The roll needs 5+, 4+, 3+, then 2+ from Round 12 through
Round 15, respectively. Players ejected from Zones 3 and 2 lose up to 2
Energy and discard their lowest cards until they lose at least 2 carried
gold or run out of cards. The third collapse seals the entrance and kills
players underground.

Challenge the boss from its gate tile or any of the eight surrounding squares
(including diagonals and the entrance side of the zone boundary) for 1 Energy. The boss has 28 HP, uses local default combat values 5/5/6/8/11/13, and starts
each fight at full health. Defeating it banks the 35-gold hoard and ends the
match immediately. The killer qualifies for scoring alongside living
players already on Surface. Without a boss kill, living players on Surface
qualify after Round 15. Rank by remaining banked gold and share ties.

### Godot setup and playtesting

The opening menu starts either lineup with a fresh seed and the same
numerical preset. Match Setup previews the generated layout for its
editable seed. Custom map mode supports hand-painted sites and the
original fixed preset. Saved matches restore their exact layout.
Local setup supports one to five seats, with any mix of humans and computer
opponents. Players can choose names of up to 20 characters from Player names
or Custom setup. Online players enter their own name before creating or joining
a room. Blank names use the default seat label. Names appear on the board,
turn prompts, combat cards, standings and results, and survive saved matches
and seat reconnects. New online rooms use five-character, case-insensitive
codes with visually distinct letters and digits. Bot difficulty sets one to four turns of lookahead, including
the current turn. Standard uses two. Bots compare when they can reach a
site, mine, and bank through clear draws or fights. They reconsider after
each action. The bottom turn bar shows the round, active player, Energy,
and turn controls. Details opens the hand, standings, and event log.
Menu contains Controls, Audio, Setup & Balance, Save, Load, and animation
settings. Board inspection shows location and site type. The round
display shows the boss's current zone after it arrives.

Each zone has a 3D card stack on a stone ledge alongside the board. When
an active human can mine, the site and its stack light up and the action
tray offers **Draw** with the card count and Energy cost. Either the button
or the glowing stack draws from the same shared deck. Cards lift, flip,
and land beside the stack in order. A fight resolves before the next
card in the batch. Bot cards remain face down.

Each encounter stages the prospector opposite the enemy or rival. Dice
drop and tumble between them. The face numbers lift from their settled dice into two large attack totals.
Each player modifier appears separately, floats into its number, and updates
the running total before the next modifier. The enemy's face-to-attack lookup
has its own labeled replacement step. Final totals compare before the winner
lunges; ties have no hit. Damage and Shield reduction share one outcome line. Player and enemy
reference cards flank the arena, each with original character art, the current
Energy or HP pool, and all six die-to-attack outcomes. The rolled face
highlights its table entry. Player tables include the current exchange
bonuses and drop a spent Grenade on the following exchange.
A human-initiated fight waits for Roll on each exchange and Continue
at the outcome. In online play, each participating human controls their own
encounter playback, including a defending player in a duel. Incoming match
updates preserve a participating human's fight. When the fight finishes, the
client catches up to the latest board without replaying old public turns.
Uninvolved viewers watch public encounters automatically, and newer turns
replace stale spectator playback. A notice explains when a manual fight is
behind the live match, with Skip to live available. Bot-initiated fights use the same stage and play through
automatically. Skip animation settles the action immediately. The close
opening camera frames the expedition entrance inside a torchlit dungeon,
and Home frames the board and three stacks. Camera movement works with
HUD focus, in-game menus, combat, and handoffs. Text controls retain
editing keys. Right-drag and wheel zoom work over exposed board space.
The Audio dialog sets independent Ambience and Effects levels.
Final results list ranked survivors, ties, and seats
that were lost or remained underground. Bots rank available
mining sites by expected gold using each zone's configured Treasure and
Monster odds, Treasure values, and the site's draw count. They weigh mining,
travel, combat risk, and whether they can get back to Surface before closing.
A native match assigns each bot a distinct style from Banker, Delver,
Prospector, Duelist, and Boss Hunter. Each style has four variants that
favor early banking, longer trips, Shields, or Boots. The current bot's
style appears in the turn status. Bots sometimes take a similarly rated
mining site or an equally short route, and keep their assigned style for
the match. Duelists are more willing to interrupt a mining turn for a
favorable duel. Boss Hunters can detour to set up a boss fight at the same
minimum estimated odds used by the other bots. Every bot uses public
information and its own hand.
The setup editor changes tile contents and gateway columns and rejects
disconnected layouts. The Enemies tab edits HP and d6 faces and displays
exact single-fight odds at different Energy levels. Bot-only comparisons
use the same board, seats, and seeds and report card draws, duels, and
boss attempts and defeats. The Rules tab can load fixed counters by
turning off rolled enemies. Player duels can be switched separately.

## Earlier solo expedition prototype

The solo playtest uses a 6×10 square cave board with seeded terrain and fixed cave entrances. Draw and flip one illustrated character card at random with one passive ability, choose a starting tile on the Surface, and spend Energy on individual tile steps. Delve for treasure and return to the Surface to extract. Energy replaces the two-action limit in this prototype. Start with 4, add 2 at the beginning of later rounds, and carry unspent Energy up to 12. A discovery ruin displays an unexplored card stack on a stone plinth. First entry draws from the seeded Discovery deck. Treasure and Equipment outcomes draw again from their respective decks; Monster and Nothing resolve on the Discovery card. Afterward the tile shows a spent marker. Treasure cards roll a value within the range on their definition. Values stay in the player's private hand until the final score. At each Prospector’s Gateway, the player can trade their lowest-value Treasure card once for a random Equipment card they do not already own. Equipment is public, and the Flashlight makes dark-zone moves cheaper. A Monster card resolves an immediate die check. The boss appears in Deep on round 10. It advances row by row toward the Surface, with its pace derived from the round-15 deadline. Rows behind the boss collapse. If the expedition has not extracted or defeated the boss at the deadline, the cave wins. A successful boss fight ends the solo run and awards a treasure hoard. Roaming monster timing, equipment-gated mining, and multiplayer boss scoring are open. The civilization rules below describe the earlier prototype.

## Standalone web balance simulator — equipment, farming and area collapse

This section scopes the November 18 request to the localhost balance tool in
`outputs/local_web_simulator/`; it preceded the Godot Dice Expedition port above.
The user requested energy-budget movement without a separate step cap, purchased
equipment for efficient traversal, Boots giving two ordinary steps per Energy,
one repeatable two-card farm in each zone costing 2 Energy, a winding route
between alternating chokepoints, and a dice-driven boss that collapses whole
zones while ejecting players toward the Surface.

Implemented balance proposals: start at (0,0); Surface entry at column 0,
Zone 1→2 gate at column 5, Zone 2→3 gate at column 0. Farms are (0,3), (5,6),
and (5,9), opposite the deeper gate or deep entrance. Deepest-farm return is
24 adjacent steps. Shops sell permanent Boots (3 loot), Flashlight (3 loot),
and Climbing Kit (5 loot). Darkness multiplies Zone 2/3 movement by 3 without
Flashlight; rough ground multiplies Zone 3 by another 2 without the Kit.
Boots halve movement costs, including on retreat. Shop spend reduces scoreable
carried treasure. Prices and multipliers remain editable test values.

Regular mines draw one card and special farms draw two in one activation.
Each site permits one paid activation per player per turn, defaulting to
2 Energy. Players can visit and activate several sites in a turn. Arrival
retains the ordinary first-entry draw. Most AI routes use an editable paid
activation quota before advancing. The deep route advances when the gate opens.
Normal discoveries remain once per player per tile. All draws share the
Treasure, Monster, Enhancement and Nothing odds, and use a separate potion roll.

Boss test defaults: arrive in Zone 3 on turn 12; one shared d6 at the end of
each game round; on 4+ collapse its current zone and advance 3→2→1. Failed rolls
hold position. Collapsed areas stay closed. Zone 3 and 2 ejections move players
to the preceding gate, costing 2 carried loot and up to 2 Energy by default.
On the third successful advance, the monster seals the entrance and kills
everyone still underground. Only extracted survivors qualify for the final
ranking by banked treasure. Ties share first, and a game with no escapees has
no winner. The legacy loot model described here applies to the standalone balance simulator.

The web simulator also tests a ten-item permanent shop catalog and five
single-use potions. Gear slots, item prices, purchase priority, and potion
discovery chance are experimental balance settings. Purchases compete with
bankable loot. Potions can be found after ordinary encounters or farm draws
and use a separate inventory. The catalog and auto-use policy are documented
in the [balance lab README](../outputs/local_web_simulator/README.md).
The gear balance experiment adds mixed shoppers whose purchase order responds
to price. Its Trail Map stacks with Boots, and its Safety Harness reduces
ordinary knockdown pushback by one zone. The comparison prices are playtest
settings, with confirmation results recorded in [Status](STATUS.md).

In the Zone 3 test, monster attack defaults to 3 instead of 5. One fight
costs 9 Energy with default combat settings, or 7 with a Cave Blade. The first
discovery at the configured Zone 3 entrance grants one Energy Tonic per player
after the encounter. The tonic restores up to 3 Energy on a later action and
uses the potion inventory. The gate reward is independent of the random
potion roll and can be switched off for comparisons.

The standalone model also supports command-driven agent matches. Each seat
chooses legal movement, mining, shopping and extraction commands instead of
following a fixed AI policy. Returning to Surface offers explicit extraction.
The boss resolves after every active seat finishes its turn. Agents compete on
the existing escapee scoring, with independent encounters and no player combat.
See the [agent protocol](../outputs/local_web_simulator/AGENT_PLAY.md).

Map Lab tests editable gate, farm, shop and rock positions on the 6×10 board.
Its text map keeps the three zone bands and one boundary gate per band.
Any underground tile may be a farm, and any zone may have zero farms.
Each gate can move to any column where both tiles are walkable.
Simulated delvers walk legal adjacent paths on the chosen layout and use the
same gates to retreat. The original snake and alternate layouts are available
as balance scenarios.

For route balance tests, Map Lab compares a current farm with tiles that add
2, 4, or 6 steps to the shortest gate-to-gate route in Zone 1 or 2. An
optional detour limit lets the AI skip expensive farms. An optional retreat
policy commits when its gear-adjusted return requires the remaining energy
refills minus a configurable slack budget. Fixed-turn retreat remains the
default. Matched trials can also remove one gear item to measure its value
on the same board.

### Dice expedition in the Python simulator

In regular Dice simulations, bots choose mining sites using the configured
deck odds, including exact Treasure profiles when enabled. The adaptive
policy assigns Banker, Delver, Prospector, Duelist, and Boss Hunter styles
with four secondary preferences per style. Replays show each bot's
assignment. Fixed-route studies still support explicit depth assignments.

The November 22 dice rules are the current viewer default. Players start
with 2 Energy, gain 2 at the start of each later round, and carry up to 10.
Starting Energy and the round refill are independently tunable. A step costs 0.5
Energy before equipment. Zones are open from round 1 and use the existing
gates. Players may pass other pawns if they can reach an open square with
their remaining Energy. Only the Surface Exit may be shared at turn end.

Regular mines cost 1 Energy and draw one card. Farms cost 2 Energy and
draw two cards. Each site can be used once per player per turn. Movement draws
no cards. Mining an adjacent rock in the same zone costs 1 Energy and clears
it without a draw.
There is no hand limit or Discard Phase.

Each zone has a shared 50-card deck. Dice mode lets the lab set the Monster
and Treasure counts, and the remaining slots after the fixed Item cards
are Nothing cards. The viewer's default Dice and rolled-combat presets
use these decks.

| Zone | Monster | Treasure | Nothing | Item | Treasure value |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 10 | 15 | 15 | 10 | 4–5 |
| 2 | 13 | 23 | 4 | 10 | 3–6 |
| 3 | 17 | 28 | 0 | 5 | 8–12 |

Treasure cards keep a seeded value from their zone's editable range.
Arrival at the Surface Exit banks
the hand and play continues. Shops can spend both carried and banked
Treasure cards, choosing the lowest-value carried cards first and then
the lowest-value banked cards. Only players on Surface at the deadline
qualify for ranking by remaining banked gold.

Combat starts as soon as a Monster is mined. Each exchange deals d6 plus
sword and item bonuses to the monster. If it survives, it deals its attack
minus shield level to the player's Energy, with a minimum hit of zero.
Default HP ranges are 1–3, 4–6 and 7–11. Attack is 1, 2 and 3, and bounties
are 1, 2 and 3. A combat hit that leaves zero Energy drops all carried
Treasure, ends the turn, and pushes the player back the configured number
of zones. The default is one. A killing blow prevents a counterattack.

Equipment starts empty. Surface shops sell Level 1 sword, Level 1 shield,
and Boots at 2, 2 and 3 cards. Blacksmiths upgrade one level at a time up
to their zone's level. Upgrades cost 2 cards. Sword levels add 1–3 damage,
shield levels absorb 1–3 Energy per counterattack, Bow adds 1 damage per
exchange, and an armed Grenade adds 4 on the next exchange. The Zone 3
entrance tonic and deep cache remain available on first arrival. The
current layout, boss and round limit carry over.

The five-seat no-cache balance preset uses gold-value purchases. The first
Sword and Shield each cost one gold and can be bought at marked
underground shops. Boots cost two gold and are sold on Surface. Sword
damage is +2/+3/+4 at levels 1/2/3 in this preset. Blacksmith upgrades
cost two gold per level, and Shield absorption stays at +1 per level.
The shop deducts the exact price from carried Treasure value first, then
banked value. A single card can cover the price and retain its remaining
value as change. Coupon reduces the price by one gold.

The no-cache preset also charges 1 Energy for each Move action, whether
the player travels one or two orthogonal squares. Boots raise the maximum
to four squares at the same price. Speed Potion doubles the range of the
next Move and is consumed even if the player chooses a shorter move.
Movement follows open tiles and gates along a shortest path. Pawns can
be passed but cannot share a Move's destination outside the Surface Exit.
The preset starts with 4 Energy and gains 2 per later round. The larger
opening pool gives deeper routes a head start without increasing repeated
farming income.

The simulator's Settings search can test a shared limit on each farm's
activations per round, alternate Boots reach, Shield block per level, and
entrance Tonic strength. The no-cache preset uses the existing one-use
personal farm limit with no shared quota, four-square Boots, one Energy
block per Shield level, and a three-Energy Tonic.

Large Study can also test exact counts by printed Treasure value. This
experimental deck option preserves the 50-card limit, fixed Item cards
and non-refilling piles. A zone continues to use its current min/max
value range unless an exact profile is selected.

### Python combat playtest

The optional Combat playtest starts from the five-seat no-cache Dice rules.
Players can spend 1 Energy to challenge an adjacent opponent in the same
underground zone. Both players must have Energy left after the challenge cost.
The challenger strikes first. Alternate d6 strikes with Sword, Bow, and armed
Grenade bonuses, minus Shield block, with at least 1 Energy damage per hit.
At zero Energy the loser hands over all carried Treasure, is knocked back
toward Surface, and forfeits any remaining turn that round. Banked gold is safe.

The boss appears at the Zone 3 gate at the start of Round 12. The gate remains
passable. After every player has acted, one shared d6 determines whether the
boss closes the current zone and moves to the next gate toward Surface.
Within the standard match, advance when round number + d6 is at least 17.
The thresholds are 5+, 4+, 3+, then 2+, and follow the arrival round if it is
changed. The threshold stays at 2+ in longer games. Ejection and sealing use
the existing collapse penalties.

Players can spend 1 Energy to fight from the boss marker or an adjacent tile
in its zone, provided they have Energy left for combat. The boss starts each
fight with 24 HP and counters for 4 damage. Defeating it immediately banks the
35-gold hoard and ends the match. The killer and living players on Surface
qualify for ranking by banked gold. Ties share first. Boss HP, attack, and
hoard are initial playtest values.

### Rolled monster attacks in the Python combat playtest

The rolled preset divides each zone's existing Monster cards among Balanced,
Striker, and Tank profiles. Extra slots go to Balanced first, then Striker.
Strikers have lower HP and higher average damage. Tanks have higher HP
and lower average damage. Each profile has fixed HP and six editable damage
values, one for each d6 face.

The player strikes first. A surviving enemy rolls its own d6. The Shield
reduces the resulting hit to a minimum of zero. The Sword adds 2, 3, or 4
damage depending on level. The Shield blocks 2, 3, or 5. These gear values
also apply to player duels in the rolled preset. The balance checkpoint is
2 Energy after mining, with a target of roughly 20%, 50%, and 75% wins
against each zone's Striker with no gear, a zone-level Sword, or a
zone-level Shield, respectively.

The boss rolls 1, 1, 2, 4, 7, and 9 damage on its six faces for an average of
4 before Shield block. The calibrated preset uses 32 HP and keeps the
35-gold hoard and early scoring rule. The playtest target is 5–8% of standard
matches ending with the boss defeated. Load the fixed-counter combat preset
to use the earlier enemy and gear values.

### Earlier shared-deck rules in the Python simulator

The November 21 balance brief for the Python simulator defines three action
types: **Move**, **Mine**, and **Combat**. The four card categories are
**Tools/Items**, **Monster**, **Treasure**, and **Nothing/Disaster**.

| Zone | Monster cards | Treasure cards | Nothing/Disaster cards | Item cards | Total |
| --- | ---: | ---: | ---: | ---: | ---: |
| 1 | 10 monster variations | 15 | 15 | 10 | 50 |
| 2 | 15 | 20 | 5 | 10 | 50 |
| 3 | 20 | 25 | 0 | 5 | 50 |
| Total | 45 | 60 | 20 | 25 | 150 |

All players draw from the same deck in each zone. Drawing a Monster starts
Combat immediately as part of the draw. The deck stops supplying cards when
empty. A knockdown interrupts a two-card batch before the next draw. Monster
cards have unique labels and use editable zone HP and attack values. The
initial HP defaults are 5, 8 and 12. The Nothing/Disaster slots resolve as
Nothing until disaster effects are defined.

Equipment includes one sword that starts at level 1 and upgrades twice, one
pair of Boots, and three shield levels as the first playtest interpretation
of the three shields. An upgrade costs two Treasure cards by default. Each
sword upgrade saves 2 Energy per monster and each shield level saves 1.
Boots cost three Treasure cards by default and halve walking cost. Shops
take the lowest-value Treasure cards first. These values are adjustable.

The 25 item cards use the ten types below. The initial copy allocation is
listed in the simulator README for playtest review.

| Item | Duration | Effect specified in the brief |
| --- | --- | --- |
| Pickaxe | Temporary | Look at the top two cards and choose one. |
| Bow | Permanent | Attack from range. |
| Speed Potion | Temporary | Halve the Energy cost of the next step. |
| Energy Potion | Temporary | Restore up to 3 Energy by default. |
| Energy Canister | Permanent | Add 1 Energy to each future round refill by default. |
| Grenade | Temporary | Attack item. |
| Shovel | Temporary | Draw two cards for 2 Energy. |
| Teleport Potion | Temporary | Move any player within the zone. |
| Thief’s Tools | Temporary | Steal a Treasure card from another player's hand. |
| Coupon | Permanent | Reduce an item shop price by one Treasure. |

Pickaxe privately shows two cards. The unchosen card stays on top. The
permanent Bow applies a ranged opening shot on an encounter and saves 2
Energy by default. An armed Grenade applies once on the next fight and saves
4 by default. Teleport Potion targets an active player and an open tile in
the same zone. Thief’s Tools selects a random Treasure from the target's
private hand. Temporary items in the initial rules each have one use per
copy. Shared decks are the viewer's default, with the previous probability
model available by switching them off in settings.

## Confirmed requirements

| ID | Requirement | Source status |
| --- | --- | --- |
| C01 | Shared mechanics with unique faction bonuses, not faction-locked technology or victory rules | Explicit Q19 |
| C02 | Era advancement requires population, research, and civilization milestones | Explicit Q16 |
| C03 | Economy, Military, Science branches; era gates; technologies purchased independently with prerequisites | Preserved in Q16 request and synthesis |
| C04 | Faster late-game research remains a possibility, not automatic free research | Explicit Q16 preservation request |
| C05 | Neutral civilization advances at fixed rounds and uses event cards for behavior | Explicit Q17 |
| C06 | Final catastrophe revealed in advance, followed by survival requirements | Explicit Q18 |
| C07 | Two actions per player turn and automatic production | Preservation request and synthesis |
| C08 | Dice combat, unit advantages, and multiple win paths | Preservation request and synthesis |
| C09 | One or two long seasons, random starting season, global effects; second season follows normal sequence | Supplied synthesis |
| C10 | Resource territories, player pieces, hostile neutral outposts, movement restrictions | Supplied synthesis |
| C11 | Preserve proposed 15-round structure while prototyping | Explicit preservation request; count remains a proposed design parameter |

No agent should silently shorten the match, add research to every branch upon era advancement, give factions exclusive victory conditions, or replace dice outcomes with physical simulation.

## High-rated requirement traceability

These are the 13 requirements identified as rated 4/5 or 5/5 in the supplied synthesis. Individual scores are not available except where quoted in that history.

| Requirement | Concrete design representation | Validation milestone |
| --- | --- | --- |
| Physical pieces | Visible miniature units, buildings and outposts; retain printable concept inventory below | M2 / M6 |
| Different group sizes | 2–4 civilizations with map and objective scaling | M5 |
| Dice | Visible d6 combat results | M4 |
| Clear effect cards | Short event text, exact targets and fallback | M4 |
| High-risk attacks | Optional committed material for a bonus, spent even on defeat | M4 |
| Delayed effects | Catastrophe warning before resolution | M5 |
| Multiple win paths | Science, territory, economy, final survival score | M5 |
| Volatile final turn | Contested holdings and survival preparation | M5 |
| Event/effect tiles | Ruins, passes, resource sites and strategic outposts | M4 |
| Easy setup | Presets and seeded setup, no manual resource bookkeeping | M2 / M5 |
| Random disasters | Seeded catastrophe draw and environmental events | M5 |
| Consistent actions | Common action menu for all factions | M3 |
| Movement obstacles | Impassable terrain and seasonal blocking | M1 / M4 |

The digital adaptation represents physical pieces visually; it does not literally satisfy a physical manufacturing requirement. Keep the board-game reference available if a physical deliverable is still needed.

## Proposed prototype rules

Everything numerical or named below is a proposal for testing, not an additional confirmed interview answer.

### Map, components and setup

Start with a radius-two axial hex map: 19 tiles for two-player tests. Later author symmetric 25-tile layouts for three or four players; do not assume an irregular layout is balanced. Terrain: orchard/farmland (Food), mine (Materials), research site (Knowledge), ruins (one-time reward), mountain (impassable), pass (seasonally blocked), neutral stronghold (strategic objective). Stable tile IDs resolve ties.

Each tile has terrain, controller, production building slot, protection flag and depletion status. Population is a civilization statistic, separate from military unit count. One production building per tile; protection is an upgrade, not a second production slot. Settlement capacity and unit stacking need playtesting; initial stack cap is three.

Setup: choose map and factions, give each civilization a settlement with adjacent accessible expansion, place neutral outposts at preset sites, randomize starting season and shuffle decks with a match seed, initialize Era I and Round 1. Give each civilization 2 population, 2 units, 2 Food, 2 Materials and 1 Knowledge. For the first implementation, guarantee access to all three resource types and a capital baseline of 1 Food, 1 Material and 1 Knowledge each round to prevent resource softlocks. This baseline is a new balancing proposal.

Reference physical inventory: 25 tiles, 4 settlements, 32 player pawns, 20 production markers, 8 laboratories, 8 neutral outposts, 12 neutral units, 60 resource tokens, 4 player boards, 20 neutral cards, 6 catastrophe cards, 3 objective cards, 4 season cards, 2 d6 and a round/era tracker. Digital equivalents need not enforce these physical supply limits. Inventory has not been reconciled against maximum token demand.

The solo sandbox defaults to a seeded board of square tiles with adjustable width and length. The optional hex layout offers 19, 37, 61, 91, or 127 tiles. The board descends from the Surface through the Entrance Zone and Twilight Zone to the Deep Zone. Players start on the grassy Surface shelf, one tile row deep. Two stone cave mouths lead down to the level expedition board. A low rock ledge separates it from the Entrance Zone, and units hop across the height change. Prospector’s Gateways mark the two deeper crossings in the expedition. Gateway stalls mark the passages, and trade is deferred. The current sandbox skips mountains and quarries. The zones distinguish scenery and ground color. The cave surrounds the camera and nearby rock fades as the player orbits or zooms. Cavern regions, ravine crossings, and deeper-area progression are deferred.

### Factions and economy

All factions share actions, technologies and objectives. Initial bonuses are deliberately one-time for easier comparison:

| Faction | Proposed starting bonus |
| --- | --- |
| Cultivators | +2 Food |
| Scholars | +2 Knowledge |
| Wardens | +1 military unit |
| Salvagers | +2 Materials |

Controlled active production buildings yield one indicated resource per round, modified by season and technology. Food grows population and supplies survival; Materials build and recruit; Knowledge purchases research. No fourth resource in v0.1. Capture changes future production; it does not generate another payout in the current round.

### Round and action order

At the start of each round: apply scheduled neutral-era change, season transition and catastrophe reveal; then produce once for all civilizations. Each player then takes up to two actions in turn order. Ending a turn early forfeits remaining actions. Resolve one neutral event after all player turns. Check early victory at the end of the world phase, then resolve the catastrophe after Round 15 if no early winner exists. Rotate first player each round.

This end-of-round victory check and rotating initiative are proposals to give every player equal turns. If several early objectives are achieved together, compare final-score formula, then surviving population, then share victory if still tied.

| Action | Candidate rule / cost |
| --- | --- |
| Move | Move one owned stack to an adjacent traversable tile; hostile destinations require Attack |
| Build | Pay 2 Materials for a producer on an owned tile, or 3 for settlement protection |
| Research | Buy one eligible technology at its listed Knowledge cost |
| Recruit / Grow | Pay 2 Materials for one unit at an owned settlement, or 2 Food to gain one population |
| Attack | Commit an adjacent stack and resolve one battle; costs one action |

Repeat actions are allowed. Move onto an empty unowned tile to claim it. The capital cannot be captured in the first prototype, preventing early player elimination; surrounding production remains contestable. This protection is a proposal requiring balance review, not a confirmed requirement. Diplomacy, trading and sabotage actions are not yet specified; do not add them simply because historical examples mention them.

### Eras and research

Three proposed eras: Survival, Development, Advanced. Automatically advance after an accepted action when all gates are met; advancement consumes no action, grants no technology, and never reverses after population loss. Milestones are persistent achievements; territorial objectives use current ownership.

| Transition | Population | Purchased technologies | Milestones |
| --- | --- | --- | --- |
| I → II | 3 | 2 | 1 distinct milestone |
| II → III | 5 | 4 | 2 distinct milestones total |

Candidate milestones: build three producers; capture a neutral outpost; protect a settlement. Each can be earned once, with stable IDs. At least two should be achievable without combat.

Each branch has one technology per era initially. Within a branch, purchase the preceding technology first; era access alone never satisfies this prerequisite. Candidate costs: 2 / 4 / 6 Knowledge.

| Branch | Era I | Era II | Era III |
| --- | --- | --- | --- |
| Economy | Cultivation: +1 total Food production per round | Logistics: Build costs −1 Material, minimum 1 | Automation: +1 yield per active producer |
| Military | Arms: +1 attack strength | Fortification: +1 defense strength | Coordination: an additional +1 attack strength |
| Science | Study: +1 total Knowledge per round | Laboratories: future technology costs −1 Knowledge, minimum 1 | Adaptation: unlock research survival project |

Laboratories explores faster late research while retaining separate purchases and the two-action budget. It does not retroactively refund purchases. Exact discounts, bonuses, project costs and technology count must be tested for science snowballing.

### Neutral civilization: Remnants

The first playable Remnants hold fixed sites and defend when attacked. Place one outpost per starting area and one shared stronghold per complete pair of civilizations (2–6 civilizations). Strongholds sit near the center. Capturing a site grants its hex. Automatic site production is deferred. The solo sandbox previews the counts on the existing 127-hex map. Future match maps will add territory as the civilization count grows while keeping travel distances to nearby outposts similar.

A quarry or research landmark exists on the tile before construction. The production build adds a small crew house on that same hex and activates the existing next-round payout.

The following event and era rules describe a later version.

Era I in rounds 1–5, Era II in 6–10, Era III in 11–15. Neutral progression is independent of all player progress. Use one neutral event per world phase, initially a 20-card deck with five copies each of Raid, Fortify, Expand and Exploit. Shuffle once from the seed; discard after use; reshuffle discard deterministically only if exhausted.

- Raid: choose the lowest-ID neutral outpost with an adjacent hostile non-capital tile; attack its lowest-ID eligible tile with its garrison, leaving one defender behind. If fewer than two garrison units exist, the outpost cannot raid.
- Fortify: add one garrison unit to the lowest-ID neutral outpost below the cap of three.
- Expand: claim the lowest-ID empty, traversable, unowned tile adjacent to a neutral outpost and place one unit there. It does not become a spawning outpost.
- Exploit: claim the lowest-ID unoccupied, abandoned/depleted, traversable tile adjacent to neutral territory; never capture a capital through this effect.

If a card has no target, apply Fortify once; if Fortify is impossible, do nothing. Events never recurse. At an era transition, add one garrison per surviving neutral outpost up to the cap; neutral combat bonus equals era minus one. New outposts and unbounded spawning are deliberately deferred. Stable-ID targeting is reproducible but may create positional bias: measure it before replacing it with a seeded tie-breaker.

### Dice combat

Each side rolls one d6. Strength = roll + committed units (maximum 3) + applicable technology, terrain and era bonuses. Defenders win ties. A protected defending site adds +1. An attacker may spend 1 Material before rolling for +1 strength; it is lost regardless of outcome.

Loser removes one unit. Losing attackers retreat to their origin. Losing defenders retreat to the lowest-ID adjacent friendly traversable tile with capacity; if none exists, remaining defenders are removed. Surviving attackers occupy and capture the target only after winning. A defeated neutral defender follows the same retreat rule. Empty controlled production sites have zero units but still roll defense; a winning empty defender causes the usual attacker loss. Captured buildings survive and provide production next round.

Example: attacker rolls 4 with 3 units and Arms (+1) for 8; defender rolls 3 with 2 units and terrain (+1) for 6. Defender loses one unit and retreats; attacker occupies the mine. Present both dice and modifiers in the interface. No animation re-rolls the result.

### Seasons and environment

Select one-season or two-season mode at setup; default proposal is two seasons. Choose the starting season randomly. With two seasons, change at the start of Round 8 to the next in Spring → Summer → Autumn → Winter → Spring order. With one season, keep it for all 15 rounds. Show the schedule from setup.

| Season | Proposed global effect |
| --- | --- |
| Spring | Population growth costs 1 less Food, minimum 1 |
| Summer | Each food production site yields +1 Food |
| Autumn | Building costs 1 less Material, minimum 1 after all discounts |
| Winter | Each food production site yields −1 Food, minimum 0; designated passes close |

Permanent frost proposal: on entering Winter, unprotected orchards deplete and stop producing for the rest of the match. Apply this once, including setup if the game starts in Winter; warn before match confirmation and guarantee non-orchard food access. Protection blocks depletion. The capital baseline is not a terrain site and remains active. This harsh rule is a balance experiment and must be distinguishable from temporary winter penalties.

### Timeline, objectives and catastrophe

| Round | Scheduled changes / intended pacing |
| --- | --- |
| 1–3 | Establish economy and expand |
| 4–5 | First research gates and outpost contests |
| 6 | Neutral Era II begins before production |
| 7 | Last round of first season in two-season mode |
| 8 | Second season begins before production |
| 9–10 | Specialization and territorial pressure |
| 11 | Neutral Era III begins before production |
| 12 | Reveal catastrophe before production, giving four player turns including Round 12 |
| 13–14 | Prepare survival and contest objectives |
| 15 | Final player turns, neutral event, early-victory check, catastrophe, scoring |

This resolves the source's ambiguous Round-12 wording: reveal at the start of 12, equivalent to after Round 11. Do not describe it as only three preparation turns.

All early objectives are public and available to every faction. Candidate thresholds:

- Technological Ascendancy: Era III, Adaptation researched, and complete a research project with one Build action costing 6 Materials and 4 Knowledge.
- Territorial Dominance: control 2 / 3 / 4 designated strategic outposts for 2 / 3 / 4 players, including one initially neutral fortified stronghold. Map definitions must include enough qualifying sites.
- Economic Independence: population 6, four active producers, and at least 4 Food, 4 Materials and 4 Knowledge in storage.

These are intentionally testable candidate thresholds; there is no evidence they are equally difficult or sufficiently late. Evaluate at the common end-of-round checkpoint, not after each player's turn. Initially no arbitrary round gate; record objective completion timing.

Seed-shuffle a catastrophe deck at setup and reveal one card at Round 12. Example cards, not a complete six-card deck:

- Great Freeze: population at least 3, pay 4 Food, control a protected settlement.
- Resource Famine: population at least 3, pay 2 Food and 4 Materials, control a protected settlement.
- Remnant Siege: population at least 3, pay 2 Food, have at least two units at a protected settlement.

Pay catastrophe costs simultaneously; only survivors score. All listed conditions are visible on reveal. Adaptation's project currently supports the scientific objective; any alternate survival benefit must be specified before implementation. If nobody survives, proposed result is no winner, clearly labeled as an optional lower-rated idea in the source.

Survivor score = population + 2 × purchased technologies + active productive sites + 2 × currently held initially neutral strongholds + 2 × completed milestones. Count each category once; depleted sites are not productive. A productive stronghold can score its site point plus its explicit stronghold bonus. Highest score wins; proposed tie-break is surviving population, then shared victory. Do not award hidden points for unused resources.

### Example strategic arc

In a summer-start match, Scholars invest Knowledge in Study and Cultivation while Wardens use an extra unit to contest a mine. Round 6 strengthens neutral defenses. Autumn starts in Round 8 and makes building cheaper. The Round-12 Freeze warning makes Food and protection urgent. Capturing a food tile in Round 15 does not immediately supply Food because production already occurred; it may deny an opponent territory score, but stockpiles must have been prepared earlier. This avoids the misleading instant-harvest implication in the historical example.

## Balance questions and evidence to collect

- Four players take up to 120 actions. At 20 seconds each, actions alone consume 40 minutes. Measure whole-match time; preserve 15 rounds unless a later explicit design revision changes it.
- Record earliest objective win, win rate by faction/seat/season, resource starvation, research throughput, neutral resolution time and permanent-damage recovery.
- Science discounts and technology scoring may compound. Test paths that do not start in Science.
- Conquest transfers production and can snowball; test defensive bonus and stack cap before introducing upkeep.
- Final neutral raids can invalidate survival after a player's last action. Measure frequency and perceived fairness; consider a separate bounded final-event rule if needed.
- Winter starts and permanent depletion may remain unfair despite baseline income. Compare all four starts and both season modes.
- A tiny 19-tile map may crowd armies; map scaling and strategic outpost counts must be verified for all player counts.
- Determinism does not prove balance. Headless AI simulations supplement, rather than replace, human playtests and teaching-time measurements.

## Approved online multiplayer release

Private live rooms support two to five human players. The host configures the
existing Match Setup rules and generated or custom board, and starts with all
seats filled and connected. Invite links and codes allow guests to join without
accounts. Each browser keeps a private seat token to reconnect. Disconnected
seats remain reserved, and their turns wait for their return. Server restart
ends rooms. These requirements were approved in the multiplayer planning chat.
Implementation and acceptance evidence are recorded in STATUS.
