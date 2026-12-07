# Monster presentation verification — December 5, 2026

Nine cosmetic identities replace the displayed zone/archetype/card-number labels.
The three columns below retain the existing Balanced, Striker, and Tank profile
slots; their numerical values and encounter frequency have not changed.

| Zone | Balanced slot | Striker slot | Tank slot |
| --- | --- | --- | --- |
| 1 | Cave Goblin | Fang Bat | Mossback Ogre |
| 2 | Ember Orc | Venom Wyvern | Crystal Golem |
| 3 | Ashen Minotaur | Inferno Dragon | Obsidian Colossus |

All geometry and materials are original procedural source in
`game/presentation/dice_expedition_art.gd`; there are no external assets,
licenses, or added dependencies. The catalog changes display names only.
Serialized card names, archetypes, decks, combat events and protocols retain
their original format. Unknown custom enemies retain their label and fallback art.

## Automated verification

`validation.log` records all 22 pinned Godot checks passing on
`4.7.2.stable.official.ed1daf0bf`, followed by both Python packaging tests passing.
The new `tests/test_monster_presentation.gd` covers all nine identities,
independent cached model roots, draw/combat/log/setup names, unmodified HP and
configured attack faces, hidden-bot profile lookup, unknown custom names,
unmodified incoming events and match state, save restoration, and identical
seeded command continuation. The custom dragon profile in captures deliberately
uses 17 HP and faces 0/2/3/5/7/10 to verify that art never overrides edited stats.

The initial restricted validator could not save Godot editor settings; the
restricted standalone check also reported a macOS system-certificate error.
Full-access validator and windowed reruns passed with no engine/script errors.
No editor was using this project during the visual run.

## Visual verification

`windowed.log` records the new suite passing with Compatibility rendering on
Apple M5. All nine enemy miniatures and portraits were captured and inspected
at 1152×720 and 1920×1080, before rolling and during exchange playback.
Four contact sheets retain those 36 views. The two setup captures show the
named profile editor at both resolutions. Creature silhouettes, portrait framing,
wing/horn clearance, names and unchanged stat tables were reviewed.

`sample_*.png` retain native 256-pixel-wide nearest-neighbor samples of all
38 captures. `image_checks.json` records `gd_review.image_checks` results on
those samples: all 38 passed, with no flags. Contact sheets were composed with
Godot Image because Pillow and ImageMagick are unavailable. Full-size individual
captures are temporary local artifacts under `/tmp/aoc-monsters-captures`.

Reproduce the 36 encounter captures with a windowed run:

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path . \
  --script res://tests/test_monster_presentation.gd \
  -- --capture-dir=/tmp/aoc-monsters-captures
```

## Live Docker deployment

Deployed at https://play.dalioprojects.com/ on December 5, 2026 after the user
requested the live Docker update. Built `aoc-monsters:staged`, verified it on
an isolated localhost:8783 web container, then recreated only `game-web`.
The public package is `index.83f9f7e88d52cdf1.pck`; image ID:
`sha256:f8ac7428102b05699e0442590c8c842dcb3c3a8ca732c231a9c7adba8f755916`.

Staged and public HTTP checks verified exact package hashes, identity/gzip
content equality for package/engine JS/WASM, immutable asset caching,
revalidated HTML and a 404 on the private API path. Both endpoints passed
complete two- and five-player transport matches, seat resume and rejected
commands. Staging reused the existing multiplayer backend through nginx.

Background browser checks opened the staged and public builds and visibly
confirmed the named enemy editor. Public solo play launched into its board.
Both captured browser warning/error lists were empty. Multiplayer, public lab
and Cloudflare Tunnel kept the exact same container IDs, images and start
timestamps. The private lab was already stopped and was not started.
The temporary staging container was removed after verification.

`deployment/` retains build/deploy logs, HTTP results, transport results and
filtered before/after service identities. Rollback web image retained as
`aoc-game-web:before-monsters-20261205`. No gameplay milestone status changed.
