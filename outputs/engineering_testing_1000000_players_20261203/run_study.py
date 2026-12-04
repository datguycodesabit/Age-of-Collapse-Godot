"""Run 200,000 matched games without changing gameplay defaults.

Standard library only. Each subprocess owns one configuration/lineup output.
Raw records are gzip-compressed; completed batches can be resumed unchanged.
"""
import argparse
from array import array
from collections import Counter
import gzip
import hashlib
import importlib.util
import json
import math
import os
from pathlib import Path
from statistics import mean, stdev
import subprocess
import sys
import time

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(__file__).resolve().parent
PRIOR = ROOT / 'outputs/engineering_testing_20261203'
spec = importlib.util.spec_from_file_location('original_report_study', PRIOR / 'run_study.py')
original = importlib.util.module_from_spec(spec)
spec.loader.exec_module(original)
GAMES = 6250
BLOCKS = (40261203, 50261203)


def write_json(path, value):
    temp = path.with_suffix(path.suffix + '.tmp')
    temp.write_text(json.dumps(value, indent=2, allow_nan=False) + '\n')
    temp.replace(path)


def frozen():
    manifest = json.loads((PRIOR / 'manifest.json').read_text())
    for name, expected in manifest['source_sha256'].items():
        if hashlib.sha256((ROOT / name).read_bytes()).hexdigest() != expected:
            raise RuntimeError('Source changed since reference study: ' + name)
    return manifest


def batch(name, rotating):
    manifest = frozen()
    config = manifest['configurations'][name]
    folder = OUT / f'{name}_{rotating}'
    folder.mkdir(exist_ok=True)
    prefix_path = folder / 'retained_prefix.jsonl.gz'
    retained = iter(json.loads(line) for line in gzip.open(prefix_path, 'rt')) if prefix_path.exists() else None
    samples = []
    totals = Counter()
    draws = [0, 0, 0]
    depleted = [0, 0, 0]
    minutes = 0.0
    block_summaries = []
    started = time.perf_counter()
    with gzip.open(folder / 'games.jsonl.gz.tmp', 'wt', compresslevel=1) as raw:
        for block in BLOCKS:
            block_start = len(samples)
            for game in range(GAMES):
                seed = (block + game * original.SEED_STRIDE) % (2 ** 53)
                if retained is not None and block == BLOCKS[0]:
                    saved = next(retained)
                    assert (saved['configuration'], saved['rotating'], saved['seed'], saved['game']) == (name, rotating, seed, game)
                    routes = {int(key): value for key, value in saved['routes'].items()}
                    metrics = saved['metrics']
                else:
                    collected = []
                    routes = original.play(config['settings'], config['board'], seed, game,
                                           rotating, False, Counter(), [], None,
                                           lambda match: collected.append(original.extra_metrics(match)))
                    metrics = collected[0]
                assert sum(len(group) for group in routes.values()) == 5
                assert all(math.isfinite(row['score']) for group in routes.values() for row in group)
                win_credit = sum(row['win'] for group in routes.values() for row in group)
                assert math.isclose(win_credit, 1.0) or math.isclose(win_credit, 0.0)
                samples.append(routes)
                raw.write(json.dumps(dict(configuration=name, rotating=rotating, block=block,
                                          game=game, seed=seed, routes=routes, metrics=metrics),
                                     separators=(',', ':'), allow_nan=False) + '\n')
                for key in ('commands', 'surface', 'boss_attempts', 'boss_kills', 'collapse_deaths'):
                    totals[key] += metrics[key]
                minutes += metrics['minutes']
                for zone in range(3):
                    draws[zone] += metrics['draws'][zone]
                    depleted[zone] += metrics['draws'][zone] == 50
                if len(samples) % 250 == 0:
                    write_json(folder / 'progress.json', dict(games=len(samples), total=2 * GAMES))
            block_summaries.append(dict(seed=block, route_scores=[
                mean(row['score'] for sample in samples[block_start:] for row in sample[zone])
                for zone in (1, 2, 3)]))
    (folder / 'games.jsonl.gz.tmp').replace(folder / 'games.jsonl.gz')
    route_summary = original.summarize_routes(samples)
    # Store one route mean per matched game, preserving block/game order.
    with gzip.open(folder / 'route_means.jsonl.gz', 'wt', compresslevel=1) as stream:
        for sample in samples:
            stream.write(json.dumps([mean(row['score'] for row in sample[zone])
                                     for zone in (1, 2, 3)]) + '\n')
    write_json(folder / 'summary.json', dict(configuration=name, rotating=rotating,
        games=len(samples), seat_outcomes=len(samples) * 5, routes=route_summary,
        mean_score=mean(row['score'] for sample in samples for group in sample.values() for row in group),
        mean_minutes=minutes / len(samples), draw_means=[value / len(samples) for value in draws],
        deck_depletion=depleted, blocks=block_summaries,
        elapsed_seconds=time.perf_counter() - started, **totals))
    write_json(folder / 'progress.json', dict(games=len(samples), total=2 * GAMES, complete=True))


def audit_reference():
    wanted = {(name, rotating, 20261203) for name in
              ('baseline', 'cache_6', 'start_2', 'sequential_combat') for rotating in (0, 1)}
    config = frozen()['configurations']
    checks = []
    with (PRIOR / 'games.jsonl').open() as stream:
        for line in stream:
            recorded = json.loads(line)
            key = recorded['configuration'], recorded['rotating'], recorded['seed']
            if key not in wanted:
                continue
            name, rotating, seed = key
            collected = []
            actual = original.play(config[name]['settings'], config[name]['board'], seed,
                recorded['game'], rotating, False, Counter(), [], None,
                lambda match: collected.append(original.extra_metrics(match)))
            same = json.loads(json.dumps(actual)) == recorded['routes'] and collected[0] == recorded['metrics']
            checks.append(dict(configuration=name, lineup=rotating, seed=seed, identical=same))
            assert same, key
            wanted.remove(key)
            if not wanted:
                break
    assert not wanted
    write_json(OUT / 'reference_reproduction_checks.json', checks)
    print('Reference audit: 8/8 routes and full metrics reproduced exactly.', flush=True)


def aggregate(names, started):
    summaries = [json.loads((OUT / f'{name}_{rot}' / 'summary.json').read_text())
                 for name in names for rot in (0, 1)]
    means = {}
    for name in names:
        means[name] = []
        for rot in (0, 1):
            values = [array('d') for _ in range(3)]
            with gzip.open(OUT / f'{name}_{rot}' / 'route_means.jsonl.gz', 'rt') as stream:
                for line in stream:
                    for column, value in zip(values, json.loads(line)):
                        column.append(value)
            assert all(len(column) == 2 * GAMES for column in values)
            means[name].append(values)
    deltas = []
    for name in names:
        for zone in range(3):
            paired = [mean(means[name][rot][zone][i] - means['baseline'][rot][zone][i]
                           for rot in (0, 1)) for i in range(2 * GAMES)]
            average = mean(paired)
            margin = 1.96 * stdev(paired) / math.sqrt(len(paired))
            deltas.append(dict(configuration=name, depth=zone + 1, delta=average,
                               ci95=[average - margin, average + margin]))
    total_games = sum(s['games'] for s in summaries)
    assert total_games == 200000
    result = dict(games=total_games, seat_outcomes=total_games * 5,
        unique_seed_values=len({(b+i*original.SEED_STRIDE) % (2 ** 53) for b in BLOCKS for i in range(GAMES)}),
        elapsed_seconds=time.perf_counter() - started, summaries=summaries, paired_deltas=deltas,
        audit_executions_excluded=8)
    for key in ('commands', 'surface', 'boss_attempts', 'boss_kills', 'collapse_deaths'):
        result[key] = sum(s[key] for s in summaries)
    write_json(OUT / 'summary.json', result)
    import csv
    with (OUT / 'routes.csv').open('w', newline='') as stream:
        writer = csv.writer(stream)
        writer.writerow(['configuration','lineup','games','depth','seats','mean_score',
                         'score_ci_low','score_ci_high','win_share','surface_rate','mine_rate','later_bank_rate'])
        for s in summaries:
            for r in s['routes']:
                writer.writerow([s['configuration'],s['rotating'],s['games'],r['depth'],r['players'],
                    r['score'],*r['score_ci'],r['win'],r['escaped'],r['funnel']['mined']['rate'],
                    r['funnel']['banked']['rate']])
    print(json.dumps({k:v for k,v in result.items() if k not in ('summaries','paired_deltas')}), flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--workers', type=int, default=8)
    parser.add_argument('--batch', nargs=2, metavar=('CONFIGURATION', 'LINEUP'))
    parser.add_argument('--audit-only', action='store_true')
    args = parser.parse_args()
    manifest = frozen()
    if args.batch:
        batch(args.batch[0], int(args.batch[1]))
        return
    started = time.perf_counter()
    audit_reference()
    if args.audit_only:
        return
    planned = dict(date='2026-12-03', games=200000, seat_outcomes=1000000,
        games_per_configuration=25000, games_per_block_lineup=GAMES, blocks=BLOCKS,
        stride=original.SEED_STRIDE, python=sys.version, workers=args.workers,
        configurations=manifest['configurations'], routes=manifest['routes'],
        retained_prefix_sha256={str(p.relative_to(OUT)): hashlib.sha256(p.read_bytes()).hexdigest() for p in sorted(OUT.glob('*/retained_prefix.jsonl.gz'))},
        source_sha256=manifest['source_sha256'],
        runner_sha256=hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
        note='Fixed-depth policies; gear purchasing disabled. Two fresh seed blocks, matched across configurations and lineups. Audits excluded from experimental count.')
    # JSON roundtrip normalizes tuple fields for stable resume comparisons.
    planned = json.loads(json.dumps(planned))
    target = OUT / 'manifest.json'
    if target.exists():
        prior = json.loads(target.read_text())
        assert all(prior[key] == planned[key] for key in planned if key != 'workers'), 'Resume manifest mismatch'
    else:
        write_json(target, planned)
    names = list(manifest['configurations'])
    pending = [(name, rot) for name in names for rot in (0, 1)
               if not (OUT / f'{name}_{rot}' / 'summary.json').exists()]
    running = []
    try:
        while pending or running:
            while pending and len(running) < max(1, args.workers):
                name, rot = pending.pop(0)
                log = (OUT / f'{name}_{rot}.log').open('w')
                process = subprocess.Popen([sys.executable, '-B', str(Path(__file__).resolve()),
                    '--batch', name, str(rot)], stdout=log, stderr=subprocess.STDOUT)
                running.append((process, log, name, rot))
            for entry in running[:]:
                process, log, name, rot = entry
                code = process.poll()
                if code is not None:
                    log.close()
                    running.remove(entry)
                    if code:
                        raise RuntimeError(f'Batch {name}/{rot} failed: see {name}_{rot}.log')
            done = 0
            for name in names:
                for rot in (0, 1):
                    progress = OUT / f'{name}_{rot}' / 'progress.json'
                    if progress.exists():
                        done += json.loads(progress.read_text())['games']
            print(f'Progress: {done:,}/200,000 games; {len(running)} workers; elapsed {time.perf_counter()-started:.1f}s', flush=True)
            if pending or running:
                time.sleep(30)
    finally:
        for process, log, _, _ in running:
            process.terminate()
            process.wait()
            log.close()
    aggregate(names, started)


if __name__ == '__main__':
    main()
