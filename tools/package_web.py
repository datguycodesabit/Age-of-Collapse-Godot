#!/usr/bin/env python3
"""Content-address and compress a fresh export, optionally with a stock fallback."""
import argparse
import gzip
import hashlib
import json
from pathlib import Path
import re
from zipfile import ZipFile


def prepare(web: Path, compat_template=None) -> dict:
    loader = web / 'index.html'
    html = loader.read_text()
    match = re.search(r'const GODOT_CONFIG = (\{[^\n]+\});', html)
    if not match:
        raise ValueError('Unexpected Godot Web loader format')
    config = json.loads(match[1])
    if config['executable'] != 'index' or config.get('mainPack', 'index.pck') != 'index.pck':
        raise ValueError('Expected a fresh, unversioned Godot Web export')

    def digest(data):
        return hashlib.sha256(data).hexdigest()[:16]

    def engine_assets(data):
        # Normalize filenames so the stock fallback reuses existing browser caches.
        engine_hash = digest(b''.join(name.encode() + b'\0' + content for name, content in sorted(data.items())))
        executable = f'index.engine.{engine_hash}'
        names = {}
        for old, content in data.items():
            name = executable + old.removeprefix('index')
            (web / name).write_bytes(content)
            names[old] = name
        return executable, names

    engine_files = sorted([web / 'index.js', web / 'index.wasm',
                           *(file for pattern in ('index.*.js', 'index.side.wasm') for file in web.glob(pattern)
                             if not file.name.startswith('index.engine.'))])
    executable, names = engine_assets({file.name: file.read_bytes() for file in engine_files})
    names.update({'index.pck': f'index.{digest((web / "index.pck").read_bytes())}.pck',
                  'index.png': f'index.boot.{digest((web / "index.png").read_bytes())}.png'})
    for old in ('index.pck', 'index.png'):
        (web / names[old]).write_bytes((web / old).read_bytes())
    config['executable'] = executable
    config['mainPack'] = names['index.pck']
    config['fileSizes'] = {names.get(name, name): size for name, size in config['fileSizes'].items()}
    all_names = set(names.values())
    if compat_template:
        with ZipFile(compat_template) as package:
            compatibility = {'index' + name.removeprefix('godot'): package.read(name)
                             for name in package.namelist()
                             if name.startswith('godot.') and name.endswith(('.js', '.wasm'))
                             and 'service.worker' not in name}
        if 'index.js' not in compatibility or 'index.wasm' not in compatibility:
            raise ValueError('Stock fallback template must contain godot.js and godot.wasm')
        compat_executable, compat_names = engine_assets(compatibility)
        all_names.update(compat_names.values())
        fallback = config.copy()
        fallback['executable'] = compat_executable
        fallback['fileSizes'] = {names['index.pck']: (web / names['index.pck']).stat().st_size,
                                 compat_names['index.wasm']: len(compatibility['index.wasm'])}
        fallback['aocRequiresJspi'] = False
        config['aocRequiresJspi'] = True
        config['aocFallback'] = fallback
    html = html[:match.start(1)] + json.dumps(config, separators=(',', ':')) + html[match.end(1):]
    html = html.replace('src="index.js"', f'src="{names["index.js"]}"')
    html = html.replace('href="index.js"', f'href="{names["index.js"]}"')
    html = html.replace('src="index.png"', f'src="{names["index.png"]}"')
    if f'src="{names["index.js"]}"' not in html and 'window.aocLoadEngine(GODOT_CONFIG)' not in html:
        raise ValueError('Missing Godot engine script reference')
    loader.write_text(html)
    sizes = {}
    for name in sorted(all_names):
        file = web / name
        if file.suffix in ('.js', '.wasm', '.pck'):
            data = file.read_bytes()
            compressed = gzip.compress(data, compresslevel=9, mtime=0)
            file.with_name(file.name + '.gz').write_bytes(compressed)
            sizes[name] = {'bytes': len(data), 'gzip_bytes': len(compressed)}
    for old in names:
        (web / old).unlink()
    return sizes


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('web', type=Path)
    parser.add_argument('--compat-template', type=Path)
    args = parser.parse_args()
    print(json.dumps(prepare(args.web, args.compat_template), indent=2))
