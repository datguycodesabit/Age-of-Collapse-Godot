# Age of Collapse

A proposed turn-based 3D civilization survival game with original low-poly artwork. The current build launches Dice Expedition, a cave game based on the finalized Python preset. Play solo against bots or share the board in local pass-and-play.

## Run both apps in Docker

From the project root with Docker running:

```sh
docker compose up --build -d
```

- [Play Dice Expedition](http://localhost:8765/play/)
- [Open the Python Balance Lab](http://localhost:8765/)

The first build fetches the pinned Godot editor and Web templates. Compose
builds the game and serves it with the simulator on localhost. The simulator
opens with opposed combat. Use `docker compose down` to stop it. The named
`studies` volume keeps simulator checkpoints between runs.

For public game and simulator hostnames, see the [Cloudflare setup](deploy/cloudflare/README.md). The public simulator keeps results in memory and uses a separate container.

## Open the project

Use **Godot 4.7.2 standard edition** and GDScript. The locally verified build is `4.7.2.stable.official.ed1daf0bf`.

On this Mac:

```sh
/Applications/Godot.app/Contents/MacOS/Godot --editor --path .
```

Import `project.godot` in the project manager and press F5. Choose **Play solo**
to face four bots or **Pass and play** to share the five seats locally.
You can also launch straight into this menu without opening the editor.

```sh
/Applications/Godot.app/Contents/MacOS/Godot --path .
```

Select **Begin turn** to reveal your hand, then click a highlighted tile to
move. The farm two squares below the Exit is a good first stop. Click the glowing zone deck
to mine or farm. Use the action panel to buy gear or use items. Return to the Exit to bank your gold.
After **End turn**, bots play automatically or the next local player takes over.
The results screen ranks players who finished on Surface by banked gold.

**Save** and **Load** use one local slot, and **Load saved match** is also on
the opening menu. The **Animate** switch controls the pace of moves, card and
dice reveals, and cave collapse.

Open **Custom setup** from the menu or **Setup & Balance** during a match.
**Total seats** and **Human seats** support one to five seats
with any mix of humans and bots. Set the seed to repeat a deal. In **Map**,
choose a brush and paint the board, then select the gate columns. **Rules**
exposes Energy, movement, mining, gear, deck composition, Treasure values
and boss settings. In **Balance**, run up to 100 matched bot games to
compare the tuned rules with the preset on your chosen map. The report
shows Surface qualification, scored gold, collapse, and cards drawn per
zone. Bots estimate mining rewards from deck odds and weigh travel,
combat, and the return to Surface.

Open **Controls** at the top of the match sidebar for play and camera shortcuts.
Right-drag to orbit, scroll or press +/− to zoom, use WASD or the arrow
keys to pan with the board focused, hold Q/E to rotate, and press O for top-down
view. Home frames the board. To open the earlier solo sandbox, run
`game/presentation/main.tscn` with F6 in the editor.

```sh
sh tools/validate.sh
```

The script checks the pinned engine, deterministic generation, the earlier sandbox, and the Dice Expedition simulation and 3D input. Windowed checks and measured performance are recorded in [Status](docs/STATUS.md). Set `GODOT_BIN` to an absolute executable path on other machines.

## Project guide

- [Game design](docs/GDD.md): confirmed choices, prototype rules, requirement coverage, balance risks.
- [Architecture](docs/ARCHITECTURE.md): simulation boundaries and proposed interfaces.
- [Implementation plan](docs/IMPLEMENTATION_PLAN.md): milestones with completion tests.
- [Decisions](docs/DECISIONS.md): engine choice and technical rationale.
- [Status](docs/STATUS.md): what actually exists.
- [Agent instructions](AGENTS.md): how coding work should be carried out.

