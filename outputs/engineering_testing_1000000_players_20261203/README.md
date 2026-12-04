# 1,000,000-player matched balance study

Status: complete. `summary.json` reports 200,000 games, 1,000,000 player
outcomes and 36,391,412 accepted commands. `verification.json` confirms an
independent check of every raw game record and all reported comparisons.

This extends the December 3 4,800-game experiment without changing simulation
code, rule defaults, route policies, or the eight comparison configurations.
`manifest.json` freezes the resolved configurations, boards, policies, source
hashes, interpreter, and runner hash. Simulator source hashes must match the
earlier experiment before a batch starts.

## Design

- 8 configurations × 2 lineups × 2 seed blocks × 6,250 games = 200,000 games.
- Five seats per game: 1,000,000 player outcomes.
- Each configuration receives 25,000 games; each configuration/lineup receives
  12,500 games.
- Blocks 40261203 and 50261203 produce 12,500 distinct seed values, with no
  overlap with the 300 seeds in the earlier experiment. Seeds are reused across
  configurations and lineups for matched comparisons.
- Seat/depth assignments rotate using the original lineup function. Fixed-depth
  policies react to events but do not deliberately purchase equipment.
- Layouts are the original study's fixed boards, not newly generated maps.
- Reused seeds do not guarantee identical later events after choices diverge.
- Route confidence intervals cluster seats by game. Paired effects average
  lineup-specific route means within each seed, then use the 12,500 seed-level
  differences. Approximate 95% intervals describe simulation variability and
  do not measure model error or human behaviour. Comparisons are exploratory,
  without a multiple-comparison correction.

## Files and reproduction

Run `python3 -B outputs/engineering_testing_1000000_players_20261203/run_study.py` from
the project root. The default is eight worker processes. Completed batches can
be resumed while the source and manifest remain unchanged.

Each configuration/lineup directory contains gzip-compressed per-game records,
matched route means, progress, and a summary. `run.log` records overall progress.
The final `summary.json` and `routes.csv` combine the 16 batches.

`reference_reproduction_checks.json` records eight exact reproductions of
previous games, including full metrics. These audit executions do not count
toward the 200,000-game experiment. A separate 30-game performance diagnostic
also does not count toward the experiment. Regression-suite games likewise do
not count toward the experimental total.

The restricted Python/Godot checks are retained alongside full-access reruns.
The Python HTTP tests require localhost binding; Godot import needs its normal
macOS certificate/editor-settings access. Report final outcomes from their
completed logs, not from the initial restricted invocations.

This study measures the specified automated policies. More games do not add
human playtesting, optimized shopping, generated-board coverage, or prepared
boss-hunter evidence.

## Scope adjustment

The user changed the target while the larger run was executing. The first
6,250 complete games from each of its first eight batches were retained,
providing 50,000 games. Another 150,000 games complete the revised design.
All retained records use identical settings, policies and seeds. Their
compressed prefix hashes are in the manifest. Extra records from the abandoned
run are excluded. See `scope_change.json`.
