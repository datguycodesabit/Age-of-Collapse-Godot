# Age of Collapse Dice Expedition Playtest Rules

**Tabletop draft v0.1 · 2–5 players · Up to 15 rounds**

Delve for gold, buy gear, and get back to the Surface before the cave closes. The richest qualifying player wins. Gold counts only after you bank it at the Exit. You can head back underground after banking, and you can spend banked gold to equip yourself.

## What you need

- The board below, drawn on paper with room for pawns in each square.
- One pawn per player, one boss marker, one six-sided die (d6), and pencils.
- Three decks of 50 slips or cards, one for each underground zone. The deck recipes are at the back. Use opaque backs or folded slips. Keep extra slips for gold earned in fights and from the boss.
- One record sheet per player for Energy, banked gold, gear, and any active Speed or Grenade effect. Leave space for site coordinates used this round and a checkbox for the first-visit Tonic.
- A round track numbered 1–15. Use paper strips to cover collapsed zones.

## Board and setup

Draw a grid six columns wide and ten rows deep. Copy the sites below. A dot is an open square. All squares shown are walkable at setup.

```
          A  B  C  D  E  F
Surface 1 X  .  .  .  .  .
        =================
Zone 1  2 .  .  .  .  .  .
        3 F  .  .  M  .  .
        4 M  .  .  .  .  S
        =================
Zone 2  5 .  .  .  .  M  F
        6 .  .  .  .  .  M
        7 S  .  .  .  .  .
        =================
Zone 3  8 S  .  .  .  .  .
        9 .  M  .  .  M  .
       10 .  .  .  .  .  F
```

**X** is the Exit and Surface shop. **M** is a mine, **F** a farm, and **S** a shop. Draw an opening across each boundary at its only gate.

| Boundary | Gate squares |
| --- | --- |
| Surface ↔ Zone 1 | A1 ↔ A2 |
| Zone 1 ↔ Zone 2 | F4 ↔ F5 |
| Zone 2 ↔ Zone 3 | A7 ↔ A8 |

1. Shuffle the three decks separately and put them face down by their zones. They are shared by all players.
2. Everyone starts on A1 with **4 Energy**, empty pockets, and no gear. Keep carried gold slips and item cards in your hand. Pawn positions, Energy, purchased gear, banked gold totals, and the number of cards left in each deck are public.
3. Choose a starting player at random. Play clockwise in that same order every round. Put the round marker on 1. All gates begin open.

## Rounds and turns

In Round 1, use your starting Energy. At the start of each later round, every living player adds **2 Energy** to what they have left, up to **10**. Anyone with an Energy Canister adds 3 instead. Clear everyone's used-site and skipped-turn marks. At the start of Round 12, also put the boss on A8.

On your turn, take any number of legal actions in any order. Pay each cost before resolving the action. You may end your turn whenever no action is pending. Save unused Energy for the next round. At 0 Energy you can still take free actions, including using an Energy Potion, unless an attack just knocked you down and ended your turn.

| Action | Cost | What you do |
| --- | ---: | --- |
| Move | 1 Energy | Walk up to 2 squares, or 4 with Boots. |
| Mine | 1 Energy | At a mine, draw 1 card from its zone deck. |
| Farm | 2 Energy | At a farm, draw up to 2 cards from its zone deck. |
| Shop | Listed gold price | At a shop, buy Boots or increase Sword or Shield by one level. |
| Use an item | See item table | Apply the effect during your turn. |
| Duel or challenge the boss | 1 Energy | Meet the target and Energy requirements in Combat. |

After everyone's turn or skip, make the end-of-round collapse roll in Rounds 12–15 while an underground zone remains open. Finish Round 15 with scoring if the game is still running.

### Moving and banking

Walk orthogonally along a shortest legal route to your destination. Use gates to cross zone boundaries. You may pass through other pawns and the boss marker. Only the Exit can hold multiple player pawns at a Move's destination. Closed zones are impassable. If shortest routes tie, follow the first route found by checking directions toward row 1, then left, right, and toward row 10.

Bank all carried gold whenever you touch **A1**, including when you pass through it during a Move. Keep the banked slips separate from your hand and update your public bank total. Ending a Move on a different Surface square keeps your carried gold in hand. The first time you step onto **A8** during a Move, take one **Energy Tonic** from the supply. Each player gets this reward once.

### Mining and farming

Stand on the site, pay the cost, and cross off its coordinate on your sheet. Each player can use each site once per round. Other players can use that site on their turns. Moving onto a site draws nothing.

Resolve each card before drawing the next. **Treasure** goes into your carried hand. **Items** go into your inventory. **Nothing** is discarded. A **Monster** starts an immediate fight. Announce the enemy and roll the fight openly. Finish the whole draw before taking another action. If a Monster knocks you down, stop the draw and leave any undrawn cards on the deck. Keep any items already found. If the pile has one card left, a farm still costs 2 Energy and draws that one card. An empty pile closes all its mining sites. Keep discards out of play.

### Shopping

The Exit sells **Boots for 2 gold**. Every shop sells a **level 1 Sword or Shield for 1 gold each**. Zone 2 and 3 shops also sell upgrades for **2 gold per level**, up to the level of their zone. Buy levels in order. Starting gear slots are empty. Purchases cost no Energy.

Pay the exact price from carried gold first, then the bank. Within each pile, use the smallest slip that covers the balance. If no slip covers it, spend the largest slip and repeat. Cross out and rewrite the value on a slip if you only spend part of it. Discard slips reduced to zero. For example, buying a Shield with a carried 5-gold slip leaves one carried slip worth 4. Keeping slips separate matters for theft and collapse.

## Combat

Your strike deals **1d6 + Sword bonus + 1 if you have a Bow + 4 if a Grenade is armed**. An armed Grenade is spent on your next strike. Use the bonuses for your current gear.

| Gear level | Sword damage bonus | Shield block per hit |
| --- | ---: | ---: |
| 0 | 0 | 0 |
| 1 | 2 | 2 |
| 2 | 3 | 3 |
| 3 | 4 | 5 |

### Fighting monsters and the boss

Start the enemy at its listed HP. Strike first and subtract your damage from its HP. If it survives, roll a d6 and look up the enemy's raw damage under that die face in the combat table. Subtract your Shield block, to a minimum hit of zero, and deduct the result from your Energy. Repeat until one side goes down. A killing strike ends the fight immediately.

- **Monster defeated.** Discard it and add a single carried gold slip worth 1 in Zone 1, 2 in Zone 2, or 3 in Zone 3. Finish any remaining draws.
- **You are knocked down.** If a positive hit leaves you at 0 Energy, discard all carried gold. Keep items, gear, and banked gold. Retreat one zone toward Surface and end your turn. Discard the Monster if you drew one. A zero-damage counterattack lets the fight continue, even if you spent your last Energy on the draw.
- **Boss defeated.** Bank a single 35-gold hoard immediately and score the match. Leave the rest of your carried gold in hand.

For a boss challenge, stand on its square or an orthogonally adjacent square in the same zone. You need at least 2 Energy before paying the 1 Energy cost. Each attempt starts the boss at 32 HP. A failed attempt uses the usual knockdown rules.

### Dueling a player

Challenge an orthogonally adjacent player in the same underground zone. You need at least 2 Energy and the defender needs at least 1. Pay 1 Energy, then strike first. Alternate strikes, subtracting the defender's Shield block each time. Each duel hit deals **at least 1 Energy damage**. The first player reduced to 0 loses.

The winner takes every carried gold slip from the loser. The loser retreats one zone and forfeits any remaining turn this round. If the challenger wins, their turn continues. If the defender wins, the defender next acts at their usual place in the turn order. Banked gold and equipment stay with their owners.

### Retreat and ejection landings

From Zone 3, land at **A7** in Zone 2. From Zone 2, land at **F4** in Zone 1. From Zone 1, land at **A1** on Surface. If the destination is occupied and cannot be shared, use the open square in that destination zone closest by horizontal plus vertical distance. Break ties by earliest column (A before B), then lowest row number. If the entire zone is blocked, try the next shallower open zone using the same distance from the original destination. Resolve simultaneous ejections in seat order.

## Items

Keep found items until used. Passive items apply while held. One copy supplies the listed effect, even if you hold duplicates. Spend single-use items when activated. Speed and Grenade each have one active slot and stay armed across turns until used.

| Item | Effect |
| --- | --- |
| Bow | Passive. Add 1 damage to every strike. |
| Energy Canister | Passive. Gain 1 extra Energy at the start of each round after Round 1, within the cap of 10. |
| Coupon | Passive. Every shop purchase is 1 gold cheaper, minimum zero. Keep the Coupon. |
| Energy Potion or Energy Tonic | Gain 3 Energy, up to 10. Use only below 10 Energy. |
| Speed Potion | Double the range of your next Move, to 4 squares or 8 with Boots. Even a shorter Move uses the boost. |
| Grenade | Arm it now to add 4 damage to your next strike, including one made while defending in a duel. |
| Pickaxe | At an unused mine or farm with at least two cards left, privately look at the top two. Pay the site's normal cost and immediately resolve one of the two cards. Leave the other on top. Mark the site used. You need enough Energy to dig before looking. |
| Shovel | Pay 2 Energy at an unused mine or farm to draw up to two cards. Mark the site used. |
| Teleport Potion | While underground, relocate yourself or another player in your zone to any different unoccupied square in the same zone. A teleport does not count as a Move for the Tonic. |
| Thief’s Tools | While underground, choose another player in your zone. Take one random carried gold slip from them. Mix their gold slips face down and pick one, keeping their items and bank separate. |

## Boss and the closing cave

At the start of Round 12, place the boss on **A8**, the Zone 3 side of the gate. Its square stays passable. After the last turn of each remaining round, roll one d6 for the whole table.

| Round | Roll needed for collapse |
| --- | --- |
| 12 | 5 or 6 |
| 13 | 4 or higher |
| 14 | 3 or higher |
| 15 | 2 or higher |

On a miss, the boss holds position. On a hit, permanently close the boss's current zone.

- **Zone 3 or 2 closes.** Eject each pawn in the closing zone to the usual retreat landing. Each ejected player loses up to 2 Energy and discards their lowest-value carried slips one at a time until they have lost at least 2 gold or have none left. For example, with slips of 1, 4, and 6, discard the 1 and 4. Move the boss to **F5** after Zone 3 closes, then to **A2** after Zone 2 closes.
- **Zone 1 closes.** Seal the entrance. Everyone still underground is eliminated. Surface players finish any remaining rounds with the entrance sealed. Skip further collapse rolls.

### Scoring

Score immediately after a boss kill or after the Round 15 collapse check. Every living player on any Surface square qualifies. The boss killer also qualifies wherever they stand. Rank qualifying players by **remaining banked gold**. Highest wins, tied players share their place, and a match with no qualifiers has no winner.

## Deck recipes

Make three 50-card decks with distinct backs. Give each Treasure slip a value before shuffling. Roll a d6 for each slip using the recipe below. When instructed to reroll, keep rolling until you get a valid face.

| Deck | Treasure cards and values | Balanced | Striker | Tank | Nothing | Items |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Zone 1 | 15. Roll 1–3 for 4 gold, 4–6 for 5 gold. | 4 | 3 | 3 | 15 | 10 |
| Zone 2 | 23. On 1–4, add 2 to the roll. Reroll 5–6. | 5 | 4 | 4 | 4 | 10 |
| Zone 3 | 28. On 1–5, add 7 to the roll. Reroll 6. | 6 | 6 | 5 | 0 | 5 |

- **Zone 1 items** — 2 Pickaxes, 1 Bow, 1 Speed Potion, 2 Energy Potions, 1 Grenade, 2 Shovels, 1 Coupon.
- **Zone 2 items** — 1 each of Pickaxe, Bow, Speed Potion, Energy Potion, Energy Canister, Grenade, Shovel, Teleport Potion, Thief’s Tools, and Coupon.
- **Zone 3 items** — 1 each of Energy Potion, Energy Canister, Grenade, Teleport Potion, and Thief’s Tools. Keep the gate Tonics outside the deck.

For each Monster slip, write its zone and type. Use the matching row below for HP and damage. Each numeric column after HP gives raw damage for that die face.

| Enemy | HP | 1 | 2 | 3 | 4 | 5 | 6 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Zone 1 Balanced | 9 | 0 | 1 | 1 | 1 | 3 | 5 |
| Zone 1 Striker | 7 | 1 | 1 | 2 | 2 | 3 | 4 |
| Zone 1 Tank | 13 | 0 | 0 | 0 | 0 | 1 | 4 |
| Zone 2 Balanced | 9 | 0 | 0 | 1 | 4 | 4 | 6 |
| Zone 2 Striker | 8 | 0 | 1 | 3 | 3 | 4 | 6 |
| Zone 2 Tank | 12 | 0 | 0 | 1 | 1 | 1 | 6 |
| Zone 3 Balanced | 10 | 0 | 0 | 1 | 5 | 6 | 8 |
| Zone 3 Striker | 9 | 0 | 0 | 4 | 5 | 5 | 8 |
| Zone 3 Tank | 12 | 0 | 0 | 0 | 1 | 6 | 7 |
| Boss | 32 | 1 | 1 | 2 | 4 | 7 | 9 |

## First turn example

Start at A1 with 4 Energy. Spend 1 to move two squares to the farm at A3. Spend 2 to farm. Suppose you draw 5 gold and a Nothing card. You have 1 Energy left. Spend it to move back to A1 and bank all 5 gold, then buy Boots for 2 if you want extra range in Round 2. With Boots, you begin the next round with 2 Energy and 3 banked gold.

## Playtest notes

Start with five players if available. Record the seat count, teach time, match time, each player's first banking round and deepest zone reached, the collapse rounds, and the final standings. Write down any rule that stopped play and what the group decided at the table. After scoring, ask each player when they decided to turn back and what drove that decision.

This draft uses the current [Dice Expedition rules](GDD.md#current-dice-expedition-in-godot). The tabletop setup uses 2–5 human players, randomizes the first player, and replaces the digital random generator with shuffled slips and physical die rolls.
