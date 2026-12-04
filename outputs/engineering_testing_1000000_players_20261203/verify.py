"""Independently audit every stored game and the final reported totals."""
from collections import Counter
import gzip
import hashlib
import json
import math
from pathlib import Path

OUT = Path(__file__).resolve().parent
ROOT = OUT.parents[1]


def close(left, right):
    assert math.isclose(left, right, rel_tol=1e-10, abs_tol=1e-9), (left, right)


def main():
    manifest = json.loads((OUT / 'manifest.json').read_text())
    result = json.loads((OUT / 'summary.json').read_text())
    for name, digest in manifest['source_sha256'].items():
        assert hashlib.sha256((ROOT / name).read_bytes()).hexdigest() == digest, name
    assert hashlib.sha256((OUT / 'run_study.py').read_bytes()).hexdigest() == manifest['runner_sha256']
    summaries = {(s['configuration'], s['rotating']): s for s in result['summaries']}
    assert len(summaries) == 16
    totals = Counter()
    seeds = set()
    raw_hashes = {}
    batches = []
    matched = {name: [[0.0] * 12500 for _ in range(3)]
               for name in manifest['configurations']}
    for name in manifest['configurations']:
        for rotating in (0, 1):
            summary = summaries[name, rotating]
            path = OUT / f'{name}_{rotating}' / 'games.jsonl.gz'
            raw_hashes[str(path.relative_to(OUT))] = hashlib.sha256(path.read_bytes()).hexdigest()
            counts = Counter()
            routes = {zone: Counter() for zone in (1, 2, 3)}
            with gzip.open(path, 'rt') as stream:
                for index, line in enumerate(stream):
                    record = json.loads(line)
                    block = manifest['blocks'][index // manifest['games_per_block_lineup']]
                    game = index % manifest['games_per_block_lineup']
                    seed = (block + game * manifest['stride']) % (2 ** 53)
                    assert (record['configuration'], record['rotating'], record['block'],
                            record['game'], record['seed']) == (name, rotating, block, game, seed)
                    seeds.add(seed)
                    rows = [row for group in record['routes'].values() for row in group]
                    assert len(rows) == 5
                    assert sorted(row['seat'] for row in rows) == list(range(5))
                    win = sum(row['win'] for row in rows)
                    assert math.isclose(win, 0) or math.isclose(win, 1)
                    for zone in (1, 2, 3):
                        group = record['routes'][str(zone)]
                        stats = routes[zone]
                        group_score = sum(row['score'] for row in group)
                        matched[name][zone - 1][index] += group_score / len(group) / 2
                        stats.update(n=len(group), score=group_score,
                                     group_score_squared=group_score ** 2,
                                     group_n_score=len(group) * group_score,
                                     group_n_squared=len(group) ** 2,
                                     win=sum(row['win'] for row in group),
                                     escaped=sum(row['escaped'] for row in group),
                                     mined=sum(row['mined'] is not None for row in group),
                                     banked=sum(row['banked'] is not None for row in group))
                    counts['games'] += 1
                    for key in ('commands','surface','boss_attempts','boss_kills','collapse_deaths'):
                        counts[key] += record['metrics'][key]
                    for zone, draws in enumerate(record['metrics']['draws'], 1):
                        counts[f'depleted_{zone}'] += draws == 50
            assert counts['games'] == 12500 == summary['games']
            for zone, stats in routes.items():
                reported = summary['routes'][zone - 1]
                n = stats['n']
                assert n == reported['players']
                average = stats['score'] / n
                close(average, reported['score'])
                close(stats['win'] / n, reported['win'])
                close(stats['escaped'] / n, reported['escaped'])
                close(stats['mined'] / n, reported['funnel']['mined']['rate'])
                close(stats['banked'] / n, reported['funnel']['banked']['rate'])
                residual = stats['group_score_squared'] - 2 * average * stats['group_n_score'] + average ** 2 * stats['group_n_squared']
                margin = 1.96 * math.sqrt(counts['games'] / (counts['games'] - 1) * max(0, residual)) / n
                close(max(0, average - margin), reported['score_ci'][0])
                close(average + margin, reported['score_ci'][1])
            for key in ('commands','surface','boss_attempts','boss_kills','collapse_deaths'):
                assert counts[key] == summary[key]
            assert summary['deck_depletion'] == [counts[f'depleted_{z}'] for z in (1, 2, 3)]
            totals.update(counts)
            batches.append(dict(configuration=name, lineup=rotating, games=counts['games'], verified=True))
            print(f'PASS: {name}/{rotating}: {counts["games"]:,} raw records', flush=True)
    assert totals['games'] == result['games'] == 200000
    assert result['seat_outcomes'] == totals['games'] * 5 == 1000000
    assert len(seeds) == result['unique_seed_values'] == 12500
    old = json.loads((ROOT / 'outputs/engineering_testing_20261203/manifest.json').read_text())
    old_seeds = {(b + i * old['stride']) % (2 ** 53)
                 for b in old['blocks'] for i in range(old['games_per_block_lineup'])}
    assert not seeds.intersection(old_seeds)
    for key in ('commands','surface','boss_attempts','boss_kills','collapse_deaths'):
        assert totals[key] == result[key]
    for reported in result['paired_deltas']:
        zone = reported['depth'] - 1
        differences = [a - b for a, b in zip(matched[reported['configuration']][zone],
                                            matched['baseline'][zone])]
        n = len(differences)
        average = sum(differences) / n
        variance = sum((value - average) ** 2 for value in differences) / (n - 1)
        margin = 1.96 * math.sqrt(variance / n)
        close(average, reported['delta'])
        close(average - margin, reported['ci95'][0])
        close(average + margin, reported['ci95'][1])
    audit = dict(passed=True, raw_games_checked=200000, seat_outcomes_checked=1000000,
        unique_seeds_checked=12500, overlap_with_prior_study=0, batches=batches,
        totals=dict(totals), compressed_raw_sha256=raw_hashes,
        checks='Source hashes, runner hash, raw gzip integrity, record identities/order, all five seats, win accounting, route scores/rates/cluster intervals, seed-paired effects and intervals, final totals and seed separation.')
    (OUT / 'verification.json').write_text(json.dumps(audit, indent=2) + '\n')
    print('PASS: all 200,000 games and 1,000,000 player outcomes verified.', flush=True)


if __name__ == '__main__':
    main()
