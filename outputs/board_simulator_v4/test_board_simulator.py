"""Run: python3 -m unittest discover -s outputs/board_simulator_v4 -v"""
import random
import unittest
from dataclasses import replace

from game_simulator_gui_v4 import Settings, run_player, zone_at, next_tile, validate


class BoardSimulatorTests(unittest.TestCase):
    def quiet(self, **changes):
        return replace(Settings(), p_monster=0, p_enhance=0, p_treasure=100, **changes)

    def run_model(self, settings):
        return run_player(settings, random.Random(settings.seed))

    def test_board_has_surface_and_three_eighteen_space_zones(self):
        counts = [0]*4
        for x in range(6):
            for y in range(10):
                counts[zone_at((x,y))] += 1
        self.assertEqual(counts, [6,18,18,18])

    def test_nine_adjacent_return_steps_from_back_of_zone_three(self):
        pos = (5,9)
        for remaining in range(8,-1,-1):
            nxt = next_tile(pos, True, 3, set(), random.Random(1))
            self.assertEqual(abs(pos[0]-nxt[0])+abs(pos[1]-nxt[1]), 1)
            self.assertEqual(nxt, (5,remaining))
            pos = nxt

    def test_zone_permission_never_teleports(self):
        result = self.run_model(self.quiet(zone2_start=1, zone3_start=1, retreat_start=16))
        self.assertEqual([r['position_out'][1] for r in result['rows'][:9]], list(range(1,10)))
        self.assertEqual(result['rows'][6]['zone'], 3)

    def test_late_retreat_cannot_escape_from_zone_three(self):
        result = self.run_model(self.quiet())
        retreat = [r for r in result['rows'] if r['action']=='Retreat']
        self.assertEqual(len(retreat), 4)
        self.assertGreater(retreat[0]['position_in'][1], 4)
        self.assertEqual(result['escaped'], 0)
        self.assertEqual(result['score'], 0)

    def test_last_turn_return_banks_only_on_surface(self):
        result = self.run_model(self.quiet(turns=18, zone2_start=1, zone3_start=1, retreat_start=10))
        self.assertEqual(result['turns'], 18)
        self.assertEqual(result['escaped'], 1)
        self.assertEqual(result['position'][1], 0)
        self.assertTrue(all(r['bank']==0 for r in result['rows'][:-1]))
        self.assertEqual(result['score'], 36)

    def test_exact_payment_can_reach_surface_with_zero_energy(self):
        result = self.run_model(self.quiet(turns=2, zone2_start=3, zone3_start=3,
                                          retreat_start=2, gain=1, cap=1))
        self.assertEqual(result['escaped'], 1)
        self.assertEqual(result['rows'][-1]['end_energy'], 0)
        self.assertEqual(result['knockdowns'], 0)

    def test_unaffordable_step_preserves_rng_and_position(self):
        rng = random.Random(12)
        before = rng.getstate()
        result = run_player(self.quiet(gain=0), rng)
        self.assertEqual(result['position'], (3,0))
        self.assertEqual(rng.getstate(), before)
        self.assertTrue(all(r['action']=='Wait' for r in result['rows']))

    def test_staying_on_surface_does_not_count_as_escape(self):
        result = self.run_model(self.quiet(retreat_start=1))
        self.assertEqual(result['escaped'], 0)

    def test_income_once_per_turn_and_cost_per_tile(self):
        result = self.run_model(self.quiet(steps_per_turn=3))
        for turn in range(1, result['turns']+1):
            records = [r for r in result['rows'] if r['turn']==turn]
            self.assertEqual(sum(r['gain'] for r in records), 6)
        for r in result['rows']:
            self.assertEqual(r['action_cost'], 1)

    def test_visited_tiles_do_not_repeat_rewards(self):
        result = self.run_model(self.quiet(turns=60, zone2_start=61, zone3_start=61,
                                          retreat_start=61, steps_per_turn=5))
        self.assertLessEqual(result['visited'], 18)
        self.assertEqual(sum(r['card']=='Treasure' for r in result['rows']), result['visited'])
        self.assertEqual(result['carried'], result['visited']*2)

    def test_knockdown_pushes_three_rows_per_zone_without_banking(self):
        settings = replace(Settings(), p_treasure=0, p_enhance=0, p_monster=100,
                           hp1=100, lose_depth=1)
        result = self.run_model(settings)
        row = result['rows'][0]
        self.assertEqual(row['position_out'][1], 0)
        self.assertEqual(row['knockdown'], 'Yes')
        self.assertEqual(row['escaped'], 'No')
        self.assertEqual(row['bank'], 0)

    def test_seed_replay_bounds_and_step_adjacency(self):
        for seed in range(100):
            settings = replace(Settings(), seed=seed, steps_per_turn=3)
            result = self.run_model(settings)
            self.assertEqual(result, self.run_model(settings))
            for row in result['rows']:
                x,y = row['position_out']
                self.assertTrue(0<=x<6 and 0<=y<10)
                self.assertTrue(0<=row['end_energy']<=settings.cap)
                if row['knockdown']=='No' and row['action']!='Wait':
                    a,b = row['position_in'], row['position_out']
                    self.assertLessEqual(abs(a[0]-b[0])+abs(a[1]-b[1]), 1)

    def test_invalid_settings(self):
        for changes in ({'steps_per_turn':0}, {'steps_per_turn':61}, {'avg_roll':float('nan')}):
            with self.assertRaises(ValueError): validate(replace(Settings(), **changes))


if __name__ == '__main__':
    unittest.main()
