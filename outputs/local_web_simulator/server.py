#!/usr/bin/env python3
"""Age of Collapse simulator and optional Godot Web export server."""
import argparse
import json
import mimetypes
import os
import re
import threading
import time
import uuid
from dataclasses import asdict
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse
from engine import (ESCAPE_TEST_SETUP, GEAR_BALANCE_PRICES, METRICS, TARGET_DETAILS, TUNABLE,
                    experiment, search, route_study, settings_from, board_from, board_metadata)
from model import Settings, FIELDS, GEAR, GEAR_EFFECTS, POTIONS
from ev_audit import audit
from balance_study import analyze, PRESET as BALANCE_PRESET
from settings_presets import CATALOG, run_preset
from study_design import NUMERIC, STARTER_AXES, make_design
import large_study
import zone_decks
import dice_rules

ROOT = Path(__file__).parent/'static'
JOBS = {}
LOCK = threading.Lock()
ACTIVE = threading.Semaphore(1)
PUBLIC_MAX_GAMES = 100
PUBLIC_MAX_PLAYERS = 5
PUBLIC_MAX_ROUNDS = 30
PUBLIC_MAX_SECONDS = 45
PUBLIC_RESULT_SECONDS = 300
PUBLIC_POST_ROUTES = frozenset(('/api/simulate', '/api/cancel', '/api/map'))


def public_origin_host(origin):
    """Validate the single HTTPS origin allowed for a Cloudflare Access deployment."""
    if not origin:
        return None
    parsed = urlparse(origin)
    if (parsed.scheme != 'https' or origin != 'https://' + parsed.netloc
            or len(parsed.netloc) > 253 or len(parsed.netloc.split('.')) < 2
            or not all(re.fullmatch(r'[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?', label)
                       for label in parsed.netloc.split('.'))):
        raise ValueError('AOC_LAB_ORIGIN must be one HTTPS hostname, such as https://lab.example.com.')
    return parsed.netloc


def expire_public_results():
    now = time.monotonic()
    with LOCK:
        for identifier in list(JOBS):
            if JOBS[identifier].get('expires_at', float('inf')) <= now:
                del JOBS[identifier]


def reap_public_results():
    while True:
        time.sleep(30)
        expire_public_results()


def launch(kind, settings, specification, board, *, public=False):
    if not ACTIVE.acquire(blocking=False):
        raise ValueError('An experiment is already running. Wait or cancel it first.')
    study_id=None
    try:
        if kind=='large-study':
            study_id=specification.get('resume')
            if study_id:
                large_study.saved_design(study_id)
            else:
                study_id=large_study.create(make_design(settings,board,specification))
    except Exception:
        ACTIVE.release()
        raise
    identifier = uuid.uuid4().hex
    job = dict(id=identifier,state='running',progress=dict(phase='Starting',done=0,total=1))
    if study_id:
        job['study_id']=study_id
    stop = threading.Event()
    deadline = time.monotonic() + PUBLIC_MAX_SECONDS if public else None
    with LOCK:
        for old in list(JOBS):
            if len(JOBS) < 8: break
            if JOBS[old]['state'] != 'running': del JOBS[old]
        JOBS[identifier] = dict(**job,stop=stop)

    def progress(value):
        with LOCK: JOBS[identifier]['progress'] = value

    def work():
        try:
            if kind=='search':
                result=search(settings,specification,progress,stop.is_set,board)
            elif kind=='presets':
                result=run_preset(settings,specification,board,progress,stop.is_set)
            elif kind=='large-study':
                result=large_study.run(study_id,progress,stop.is_set)
            elif kind=='study':
                result=route_study(settings,specification,progress,stop.is_set,board)
            elif kind=='audit':
                result=audit(settings,specification,progress,stop.is_set,board)
            elif kind=='balance':
                result=analyze(settings,specification,board,progress,stop.is_set)
            else:
                result=experiment(settings, cancel=lambda: stop.is_set() or (
                    deadline is not None and time.monotonic() >= deadline), board=board)
            with LOCK: JOBS[identifier].update(state='complete',result=result)
        except InterruptedError:
            with LOCK:
                if deadline is not None and not stop.is_set() and time.monotonic() >= deadline:
                    JOBS[identifier].update(state='error', error='Simulation timed out. Try fewer games or rounds.')
                else:
                    JOBS[identifier]['state'] = 'cancelled'
        except (ValueError, TypeError, OverflowError) as exc:
            with LOCK: JOBS[identifier].update(state='error',error=str(exc))
        except Exception:
            with LOCK: JOBS[identifier].update(state='error',error='Experiment failed. See the server terminal.')
            import traceback
            traceback.print_exc()
        finally:
            if public:
                with LOCK:
                    JOBS[identifier]['expires_at'] = time.monotonic() + PUBLIC_RESULT_SECONDS
            ACTIVE.release()
    threading.Thread(target=work,daemon=True).start()
    return job


class Handler(BaseHTTPRequestHandler):
    @property
    def public_mode(self):
        return getattr(self.server, 'public_mode', False)

    def setup(self):
        if self.public_mode:
            self.request.settimeout(10)
        super().setup()

    def log_message(self, format, *args):
        # Keep polling out of the terminal.
        if not self.public_mode and (not args or '/api/jobs/' not in str(args[0])):
            super().log_message(format, *args)

    def send(self, status, body, content_type='application/json', *, game=False):
        data = json.dumps(body,allow_nan=False).encode() if content_type == 'application/json' else body
        self.send_response(status)
        self.send_header('Content-Type',content_type)
        self.send_header('Content-Length',str(len(data)))
        self.send_header('Cache-Control','no-store')
        self.send_header('X-Content-Type-Options','nosniff')
        policy = ("default-src 'self'; style-src 'self' 'unsafe-inline'; script-src 'self'; "
                  "img-src 'self' blob: data:; connect-src 'self'; frame-ancestors 'none'")
        if game:
            policy = (policy.replace("script-src 'self'", "script-src 'self' 'unsafe-inline' 'wasm-unsafe-eval'")
                      + "; worker-src 'self' blob:; media-src 'self' blob:")
        self.send_header('Content-Security-Policy', policy)
        self.end_headers()
        self.wfile.write(data)

    def local_request(self):
        host = self.headers.get('Host','')
        origins = {
            f'localhost:{self.server.server_port}': 'http',
            f'127.0.0.1:{self.server.server_port}': 'http',
        }
        public_host = getattr(self.server, 'public_host', None)
        if public_host:
            origins[public_host] = 'https'
        origin = self.headers.get('Origin')
        if host not in origins or (origin is not None and origin != f'{origins[host]}://{host}'):
            self.send(403, {'error': 'This app only accepts same-origin requests on configured hosts.'})
            return False
        return True

    def do_GET(self):
        if not self.local_request(): return
        path = urlparse(self.path).path
        if path == '/api/config':
            defaults={**asdict(Settings()),**dice_rules.DEFAULTS,'runs':100}
            return self.send(200,dict(defaults=defaults,legacy_defaults=asdict(Settings()),fields=FIELDS,metrics=METRICS,tunable=sorted(TUNABLE),board=board_metadata(),version=3,
                                      game_url='/play/' if getattr(self.server, 'game_dir', None) else None,
                                      public_limits=dict(games=PUBLIC_MAX_GAMES, players=PUBLIC_MAX_PLAYERS,
                                                         rounds=PUBLIC_MAX_ROUNDS) if self.public_mode else None,
                                      gear={name:dict(price=GEAR[name][0],enabled=GEAR[name][1],effect=effect) for name,effect in GEAR_EFFECTS.items()},
                                      potions=POTIONS,zone_decks=zone_decks.COMPOSITION,items=zone_decks.ITEMS,
                                      gear_balance_prices=GEAR_BALANCE_PRICES,escape_test_setup=ESCAPE_TEST_SETUP,
                                      search_presets=CATALOG,study_axes=NUMERIC,study_starter=STARTER_AXES,
                                      target_details=TARGET_DETAILS))
        if path == '/api/balance-preset':
            return self.send(200,json.loads(BALANCE_PRESET.read_text()))
        if path == '/api/combat-preset':
            return self.send(200,json.loads(BALANCE_PRESET.with_name('combat_playtest.json').read_text()))
        if path == '/api/opposed-combat-preset':
            preset = json.loads(BALANCE_PRESET.with_name('rolled_combat_playtest.json').read_text())
            preset['settings']['opposed_rolls'] = 1
            preset['settings']['boss_challenge_pct'] = 40
            return self.send(200, preset)
        if path == '/api/rolled-combat-preset':
            return self.send(200,json.loads(BALANCE_PRESET.with_name('rolled_combat_playtest.json').read_text()))
        if self.public_mode and (path == '/api/large-studies' or path.startswith('/api/large-studies/')):
            return self.send(404, {'error': 'Saved studies are unavailable on the public simulator.'})
        if path=='/api/large-studies':
            return self.send(200,large_study.saved_studies())
        if path.startswith('/api/large-studies/'):
            try:
                identifier,kind=path.split('/')[-2:]
                if kind=='json':
                    return self.send(200,large_study.export_json(identifier))
                if kind=='csv':
                    return self.send_study_csv(identifier)
            except ValueError as exc:
                return self.send(404,{'error':str(exc)})
            return self.send(404,{'error':'Unknown study export.'})
        if path.startswith('/api/jobs/'):
            if self.public_mode:
                expire_public_results()
            identifier = path.rsplit('/',1)[-1]
            with LOCK:
                job = JOBS.get(identifier)
                public = {k:v for k,v in job.items() if k not in ('stop', 'expires_at')} if job else None
            return self.send(200,public) if public else self.send(404,{'error':'Experiment not found.'})
        if path == '/play':
            self.send_response(308)
            self.send_header('Location', '/play/')
            self.send_header('Content-Length', '0')
            self.end_headers()
            return
        if path.startswith('/play/'):
            return self.serve_game(path.removeprefix('/play/') or 'index.html')
        assets = {'/':'index.html','/app.js':'app.js','/large-study.js':'large-study.js',
                  '/styles.css':'styles.css','/cave_balance.json':'cave_balance.json'}
        if path not in assets: return self.send(404,{'error':'Not found.'})
        name = assets[path]
        if not (ROOT/name).is_file(): return self.send(404,{'error':'Balance report is not available.'})
        return self.send(200,(ROOT/name).read_bytes(),mimetypes.guess_type(name)[0]+'; charset=utf-8')

    def serve_game(self, filename):
        game_dir = getattr(self.server, 'game_dir', None)
        if (not game_dir or Path(filename).name != filename or filename.startswith('.')
                or not filename.startswith('index.')):
            return self.send(404, {'error': 'Game file not found.'})
        path = game_dir / filename
        if not path.is_file():
            return self.send(404, {'error': 'Game file not found.'})
        mime = mimetypes.guess_type(path)[0] or 'application/octet-stream'
        return self.send(200, path.read_bytes(), mime, game=True)

    def do_POST(self):
        if not self.local_request(): return
        path = urlparse(self.path).path
        if self.public_mode and path not in PUBLIC_POST_ROUTES:
            return self.send(404, {'error': 'This tool is unavailable on the public simulator.'})
        try:
            length = int(self.headers.get('Content-Length','0'))
            if not 0 < length <= 64000: raise ValueError('Request must be 1–64,000 bytes.')
            if self.headers.get('Content-Type','').split(';')[0] != 'application/json': raise ValueError('Send application/json.')
            body = json.loads(self.rfile.read(length))
            if not isinstance(body,dict): raise ValueError('Request must be an object.')
            if path == '/api/cancel':
                with LOCK:
                    job = JOBS.get(body.get('id'))
                    if job: job['stop'].set()
                return self.send(200,{'cancelled':bool(job)})
            if path not in ('/api/simulate','/api/search','/api/map','/api/study','/api/audit','/api/balance',
                            '/api/presets','/api/large-study','/api/large-study-preview'):
                return self.send(404,{'error':'Not found.'})
            board = board_from(body.get('board'))
            if path == '/api/map': return self.send(200,board_metadata(board))
            settings = settings_from(body.get('settings',{}))
            if self.public_mode and (settings.runs > PUBLIC_MAX_GAMES
                                     or settings.players > PUBLIC_MAX_PLAYERS
                                     or settings.turns > PUBLIC_MAX_ROUNDS):
                raise ValueError(f'Public runs allow up to {PUBLIC_MAX_GAMES} games, '
                                 f'{PUBLIC_MAX_PLAYERS} players, and {PUBLIC_MAX_ROUNDS} rounds.')
            kind=path.rsplit('/',1)[1]
            spec = body.get('large-study' if kind=='large-study-preview' else kind,{})
            if not isinstance(spec,dict): raise ValueError('Experiment options must be an object.')
            if kind=='large-study-preview':
                design=make_design(settings,board,spec)
                designs=[]
                for candidate in design['candidates']:
                    farms=board_metadata(board_from(candidate['board']))['farm_distances']
                    distances=[[farm['farm_to_surface'] for farm in farms if farm['zone']==zone]
                               for zone in (1,2,3)]
                    designs.append(dict(id=candidate['id'],axes=candidate['axes'],distances=distances))
                return self.send(200,dict(design,candidates=designs))
            return self.send(202,launch(kind,settings,spec,board,public=self.public_mode))
        except (ValueError,TypeError,OverflowError) as exc:
            return self.send(400,{'error':str(exc)})

    def send_study_csv(self,identifier):
        rows=large_study.export_csv(identifier)
        try:
            header=next(rows)
            self.send_response(200)
            self.send_header('Content-Type','text/csv; charset=utf-8')
            self.send_header('Content-Disposition',f'attachment; filename="study-{identifier}.csv"')
            self.send_header('Cache-Control','no-store')
            self.send_header('X-Content-Type-Options','nosniff')
            self.end_headers()
            self.wfile.write(header.encode())
            for text in rows:
                self.wfile.write(text.encode())
        except (BrokenPipeError,ConnectionResetError):
            pass
        finally:
            rows.close()


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--port',type=int,default=8765)
    parser.add_argument('--bind', default='127.0.0.1')
    parser.add_argument('--game-dir', type=Path)
    parser.add_argument('--public-simulations', action='store_true')
    args = parser.parse_args()
    if args.game_dir and not (args.game_dir / 'index.html').is_file():
        parser.error('--game-dir must contain a Godot Web export named index.html')
    try:
        public_host = public_origin_host(os.environ.get('AOC_LAB_ORIGIN', ''))
    except ValueError as error:
        parser.error(str(error))
    server = ThreadingHTTPServer((args.bind, args.port), Handler)
    server.game_dir = args.game_dir
    server.public_host = public_host
    server.public_mode = args.public_simulations
    if server.public_mode:
        threading.Thread(target=reap_public_results, daemon=True).start()
    print('Age of Collapse balance lab: http://localhost:%s' % server.server_port,flush=True)
    print('Press Ctrl+C to stop.', flush=True)
    try: server.serve_forever()
    except KeyboardInterrupt: pass
    finally: server.server_close()
