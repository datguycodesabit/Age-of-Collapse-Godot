# Board-aware balance simulator v4

On this Mac, double-click `Run Simulator.command`. It selects the installed
modern Python/Tk runtime; macOS's old Tk 8.5 may freeze. Alternatively, run with
a Python installation that includes Tk 8.6 or later:

```sh
python3 game_simulator_gui_v4.py
```

This is an updated copy of the supplied v3 program. It leaves the Downloads original intact. It uses only the Python standard library.

## Board and return travel

The board has 6 columns and 10 rows. Row 0 is a six-space Surface. Zone 1 occupies rows 1–3, Zone 2 rows 4–6, and Zone 3 rows 7–9. Each zone therefore has 18 spaces. Coordinates are zero-based.

Players start at (3,0). A step crosses one shared tile edge. Zone turn settings allow deeper movement but never change position directly. Delvers head toward the deepest permitted row, then explore neighboring spaces, preferring unvisited spaces. Each cave space draws once per player. The six columns provide actual lateral exploration space, rather than representing 18 spaces as 18 units of linear depth.

Retreat follows the shortest open route up the current column to any Surface space. From row 9, this costs nine tile steps; entering Zone 3 at row 7 leaves seven return steps. Every step pays retreat energy and uses the configured per-turn step allowance. Loot banks only after a cave visit and voluntary return to the Surface. The last step of the last turn can extract; remaining underground scores zero.

The original defaults allow one step per turn, retreat on turn 12, and end on turn 15. That allows only four return steps. Increase “Maximum tile steps per turn” or retreat earlier to test other travel budgets. Energy regenerates once per turn. A player who cannot afford movement waits without drawing or spending. Paying the exact cost is allowed; a combat energy deficit causes knockdown. Knockdown pushes back three rows per lost zone and cannot itself bank loot.

## Inspecting results

Select **Turn-by-turn** to see the board, final position, tile coordinates, steps remaining to the Surface, and step costs. Multiple steps in one turn have separate log entries. **Export turn log CSV** includes these fields for Excel or Numbers. **Monte Carlo** still simulates players independently and displays individual and game totals.

## Scope

This is an open-board balance model, not a port of the full Godot expedition. It retains v3's energy, reward and average-combat defaults as editable experimental values. It does not model Godot's entrance restrictions, gateway routing, obstacles, finite shuffled decks, character perks, equipment, boss, collapse, PvP, or shared discoveries. Retreat draws no cards. The one-row Surface and three-row zone bands make the requested areas explicit without changing Godot gameplay.

## Tests

From this folder:

```sh
python3 -m unittest discover -s . -v
```

Tests cover zone area, adjacent travel, nine-step return, late retreat failure, final-turn banking, exact energy payment, waiting without RNG consumption, once-per-turn regeneration, repeated discovery prevention, knockdown, Surface-only non-escape, deterministic replay and board bounds over 100 seeds, and invalid settings.
