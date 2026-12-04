# Blind five-player playtest decision notes

- Match: fresh 15-round dice-rules match, five seats.
- Seed: 2026112201 (kept out of player prompts; retained in the replay save).
- Player model: `gpt-6.2-sol`, low reasoning. Luna was not exposed by the launcher.
- Accepted actions: 282 during the coordinator run; replay journal contains 286 accepted commands including the opening/resume segment.
- Purchases: none. Players found consumables/items, but no seat bought equipment.
- Replay: `blind_five_player_20261122.json`

## Per-seat outcomes

| Seat | First bank | Bought | Deepest zone mined | Final status | Banked gold |
|---|---:|---|---:|---|---:|
| 0 | None (bank 0) | None | 1 | Reached Surface, not qualified with gold; reached Zone 2 without mining there | 0 |
| 1 | Round 7 | None | 1 | Escaped; winner | 16 |
| 2 | Round 2 | None | 1 | Still underground at deadline | 7 |
| 3 | Round 5 | None | 1 | Still underground at deadline | 7 |
| 4 | Round 14 | None | 1 | Escaped | 12 |

## Route-changing decisions

- Seat 0 explored laterally across Zone 1, reached Zone 2 in round 12, then retreated as Zones 3 and 2 collapsed. The deep exploration produced no bankable treasure and ended as the only deep-route one-off.
- Seat 1 found a reliable Zone 1 mine loop, banked 5 in round 7, then mined again and used the farm on the final turn to respond to the late race. The final farm draw banked 6 more.
- Seat 2 repeatedly returned to the near-surface mine at `[0,2]`, banking 5 early and 2 later. A grenade turned a later monster into a safe 1-gold bounty, but the seat did not make a final return.
- Seat 3 banked 7 after two early mine draws, then spent late rounds scouting toward another mine and retreating; a late monster was defeated for a 1-gold bounty, but the seat remained underground at the deadline.
- Seat 4 committed to the Zone 1 farm at `[0,3]`, repeated it through rounds 7–14, and banked 12 after a two-treasure draw. The seat then recognized that the final-round energy budget could not support another farm-and-return response.

## Independently discovered patterns

- Short Zone 1 mining/farming loops were discovered by 4 of 5 seats; nobody bought gear or committed to a sustained Zone 2/3 expedition.
- Two seats independently identified `[0,3]` as unusually efficient: two cards for 2 Energy and only three steps back to Surface.
- Two seats independently relied on a mine close to Surface, treating the return path and remaining Energy as the core safety constraint.
- Several seats changed from exploration to banking after a valuable draw or after seeing the public leader's score.

## One-off outcomes and follow-up hypotheses

- Seat 0's Zone 2 attempt was a one-off strategic route and yielded zero score; test whether deeper-zone rewards are visible and attainable early enough to compete with the Zone 1 farm.
- The two-card farm dominated this seed's successful scoring when it produced treasure, while item draws and empty draws made short mines less consistent. Test multiple seeds with farm value, farm location, and the cost of returning to Surface varied independently.
- The final-round race rewarded having enough Energy to farm and return; test whether the deadline or public-bank visibility creates a predictable late sprint.
- This is one match, so these are strategy candidates for multi-seed testing, not a dominant-strategy claim.

## Player debriefs

### Seat 0

1. Strategy discovered: keep enough Energy to check tiles with a full 2 Energy after moving; an empty arrival can still lead to a useful site.
2. Plan change: two empty mine draws and occupied squares sent the player east; the Zone 2 gate was found, but there was too little Energy to mine and still get home. Collapse then prioritized Surface.
3. Next game: take `[0,1]` immediately, check nearby tiles with enough Energy to reveal a mine/farm action, start drawing earlier, and budget the return before opening a branch.

### Seat 1

1. Strategy discovered: mine in Zone 1 and bank along familiar routes; the farm at `[0,3]` was efficient.
2. Plan change: Seat 4's late public score triggered a final farm attempt, using the Speed Potion to reach it and bank 6 more.
3. Next game: skip the Surface dead end, scout `[0,3]` early, and plan each trip around the Energy needed to get home.

### Seat 2

1. Strategy discovered: use the mine two steps from Surface as a reliable loop; with 4 Energy, mine, absorb one Zone 1 hit if needed, and still bank.
2. Plan change: after Seat 1 reached 10, the player stayed for more draws instead of banking a small bounty.
3. Next game: look for a two-card farm earlier while keeping the nearby mine as a fallback; avoid spending turns on empty exploration.

### Seat 3

1. Strategy discovered: mine close to the exit and carry Energy between rounds as a combat/return buffer.
2. Plan change: occupied tiles could be passed but not mined, so the player spent too much Energy searching and especially used a dead-end Surface corridor.
3. Next game: check `[3,2]` earlier with at least 2 Energy and find a second site sooner.

### Seat 4

1. Strategy discovered: the Zone 1 farm at `[0,3]` gave two cards for 2 Energy and was three steps from the exit.
2. Plan change: a 7-gold draw put the player ahead in round 14, so the player banked rather than risked another cycle; the last-round Energy was insufficient to farm and return after Seat 1 overtook them.
3. Next game: head toward the cave entrance sooner, activate `[0,3]` with enough Energy, and carry more Energy into the final round.
