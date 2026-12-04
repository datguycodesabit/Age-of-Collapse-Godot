"""Reproduce report experiments without changing gameplay defaults (standard library)."""
import csv
import hashlib
import json
from collections import Counter
from dataclasses import asdict
from pathlib import Path
from statistics import mean, stdev
import sys
import time

ROOT = Path(__file__).resolve().parents[2]
LAB = ROOT / 'outputs/local_web_simulator'
sys.path.insert(0, str(LAB))
from balance_study import play, summarize_routes
from engine import board_metadata, settings_from
from settings_presets import match_metrics
from tune_shop import SEED_STRIDE
from tune_sites import MAPS, ROUTES

OUT = Path(__file__).resolve().parent
BLOCKS = (20261203, 30261203)
GAMES = 150  # per configuration, lineup, seed block: 600 games/configuration
VARIANTS = {
    'baseline': {},
    'start_2': {'start_energy': 2},
    'refill_3': {'gain': 3},
    'no_tonic': {'deep_entry_tonic': 0},
    'cache_6': {'deep_cache_loot': 6},
    'farm_cost_3': {'farm_cost': 3},
    'sequential_combat': {'opposed_rolls': 0},
    'original_sites': {},
}


def ci(values):
    avg = mean(values)
    margin = 1.96 * stdev(values) / len(values) ** .5
    return [avg - margin, avg + margin]


def extra_metrics(match):
    values = match_metrics(match)
    rows = [row for log in match.logs for row in log]
    values.update(commands=len(match.journal), rounds=match.round,
                  duels=sum(row['action'] == 'Challenge' for row in rows),
                  boss_attempts=sum(bool(row.get('boss_attempt')) for row in rows),
                  boss_kills=int(match.boss_defeated_by is not None),
                  surface=sum(p.escaped for p in match.players),
                  collapse_deaths=sum(p.killed for p in match.players))
    # Do not retain the large turn-time array; the exact timing assumptions live in source.
    turn_times = sorted(values.pop('turn_times'))
    values['p95_turn_seconds'] = turn_times[max(0, __import__('math').ceil(.95 * len(turn_times)) - 1)]
    return values


def main():
    started = time.perf_counter()
    preset = json.loads((LAB / 'playtests/rolled_combat_playtest.json').read_text())
    # Exact settings returned by /api/opposed-combat-preset.
    preset['settings'].update(opposed_rolls=1, boss_challenge_pct=40)
    base = asdict(settings_from(preset['settings']))
    configurations = {}
    for name, changes in VARIANTS.items():
        board = board_metadata(MAPS['original'])['layout'] if name == 'original_sites' else preset['board']
        configurations[name] = dict(settings=dict(base, **changes), board=board)
    source_hashes = {str(p.relative_to(ROOT)): hashlib.sha256(p.read_bytes()).hexdigest()
                     for p in sorted(LAB.glob('*.py'))}
    source_hashes[str(Path(__file__).relative_to(ROOT))] = hashlib.sha256(Path(__file__).read_bytes()).hexdigest()
    (OUT / 'manifest.json').write_text(json.dumps(dict(
        date='2026-12-03', python=sys.version, blocks=BLOCKS, stride=SEED_STRIDE,
        games_per_block_lineup=GAMES, configurations=configurations,
        routes=[asdict(p) for p in ROUTES], source_sha256=source_hashes,
        note='Fixed authored boards; fixed target depths; combat choices remain reactive. Same seed does not imply identical later draws after actions diverge.'
    ), indent=2) + '\n')
    batches = {}
    with (OUT / 'games.jsonl').open('w') as raw:
        for name, config in configurations.items():
            for rotating in (0, 1):
                samples, details = [], []
                for block in BLOCKS:
                    for game in range(GAMES):
                        seed = (block + game * SEED_STRIDE) % (2 ** 53)
                        collected = []
                        routes = play(config['settings'], config['board'], seed, game,
                                      rotating, False, Counter(), [], None,
                                      lambda m: collected.append(extra_metrics(m)))
                        detail = collected[0]
                        samples.append(routes)
                        details.append(detail)
                        raw.write(json.dumps(dict(configuration=name, rotating=rotating,
                                                  block=block, game=game, seed=seed,
                                                  routes=routes, metrics=detail)) + '\n')
                batches[name, rotating] = (samples, details)
                raw.flush()
                print(f'{name} lineup={rotating}: {len(samples)} games complete', flush=True)
    summaries = []
    for (name, rotating), (samples, details) in batches.items():
        controls = batches['baseline', rotating][0]
        summaries.append(dict(configuration=name, rotating=rotating, games=len(samples),
                              routes=summarize_routes(samples, controls),
                              mean_score=mean(r['score'] for m in samples for group in m.values() for r in group),
                              mean_minutes=mean(d['minutes'] for d in details),
                              surface=sum(d['surface'] for d in details),
                              commands=sum(d['commands'] for d in details),
                              boss_attempts=sum(d['boss_attempts'] for d in details),
                              boss_kills=sum(d['boss_kills'] for d in details),
                              collapse_deaths=sum(d['collapse_deaths'] for d in details),
                              draw_means=[mean(d['draws'][z] for d in details) for z in range(3)],
                              deck_depletion=[sum(d['draws'][z] == 50 for d in details) for z in range(3)],
                              blocks=[dict(seed=block, route_scores=[mean(r['score'] for m in samples[i*GAMES:(i+1)*GAMES] for r in m[z]) for z in (1,2,3)]) for i,block in enumerate(BLOCKS)]))
    # Independent unit is a matched seed/game, not a seat. Lineups share seeds.
    deltas = []
    for name in configurations:
        for z in (1, 2, 3):
            paired = []
            for idx in range(2 * GAMES):
                paired.append(mean(mean(r['score'] for r in batches[name,rot][0][idx][z])
                                   - mean(r['score'] for r in batches['baseline',rot][0][idx][z])
                                   for rot in (0,1)))
            deltas.append(dict(configuration=name, depth=z, delta=mean(paired), ci95=ci(paired)))
    result = dict(games=8*2*2*GAMES, seat_outcomes=8*2*2*GAMES*5,
                  unique_seed_values=len(set((b+i*SEED_STRIDE) % (2**53) for b in BLOCKS for i in range(GAMES))),
                  elapsed_seconds=time.perf_counter()-started, summaries=summaries, paired_deltas=deltas)
    (OUT / 'summary.json').write_text(json.dumps(result, indent=2) + '\n')
    with (OUT / 'routes.csv').open('w') as stream:
        writer = csv.writer(stream)
        writer.writerow(['configuration','lineup','games','depth','seats','mean_score','score_ci_low','score_ci_high','win_share','surface_rate','mine_rate','later_bank_rate','delta','delta_ci_low','delta_ci_high'])
        for s in summaries:
            for r in s['routes']:
                writer.writerow([s['configuration'],s['rotating'],s['games'],r['depth'],r['players'],r['score'],*r['score_ci'],r['win'],r['escaped'],r['funnel']['mined']['rate'],r['funnel']['banked']['rate'],r['delta'],*r['delta_ci']])
    print(json.dumps({k:v for k,v in result.items() if k not in ('summaries','paired_deltas')}), flush=True)


if __name__ == '__main__':
    main()
