#!/usr/bin/env python3
"""Version and precompress a fresh Godot Web export (Python standard library)."""
import gzip
import hashlib
import json
from pathlib import Path
import re
import sys


def prepare(web: Path) -> dict:
    loader = web / 'index.html'
    html = loader.read_text()
    pattern = r'const GODOT_CONFIG = (\{[^\n]+\});'
    match = re.search(pattern, html)
    if not match:
        raise ValueError('Unexpected Godot Web loader format')
    config = json.loads(match[1])
    if config['executable'] != 'index' or config.get('mainPack', 'index.pck') != 'index.pck':
        raise ValueError('Expected a fresh, unversioned Godot Web export')

    def digest(data: bytes) -> str:
        return hashlib.sha256(data).hexdigest()[:16]

    engine_files = sorted([web / 'index.js', web / 'index.wasm', *(file for pattern in ('index.*.js', 'index.side.wasm') for file in web.glob(pattern) if not file.name.startswith('index.engine.'))])
    engine_hash = digest(b''.join(file.name.encode() + b'\0' + file.read_bytes() for file in engine_files))
    executable = f'index.engine.{engine_hash}'
    names = {
        'index.js': executable + '.js',
        'index.wasm': executable + '.wasm',
        'index.pck': f'index.{digest((web / "index.pck").read_bytes())}.pck',
        'index.png': f'index.boot.{digest((web / "index.png").read_bytes())}.png',
    }
    for file in engine_files:
        names[file.name] = executable + file.name.removeprefix('index')
    for old, new in names.items():
        (web / new).write_bytes((web / old).read_bytes())
    config['executable'] = executable
    config['mainPack'] = names['index.pck']
    config['fileSizes'] = {names.get(name, name): size for name, size in config['fileSizes'].items()}
    html = html[:match.start(1)] + json.dumps(config, separators=(',', ':')) + html[match.end(1):]
    html = html.replace('src="index.js"', f'src="{names["index.js"]}"')
    html = html.replace('href="index.js"', f'href="{names["index.js"]}"')
    html = html.replace('src="index.png"', f'src="{names["index.png"]}"')
    if f'src="{names["index.js"]}"' not in html:
        raise ValueError('Missing Godot engine script reference')
    loader.write_text(html)
    sizes = {}
    for name in names.values():
        file = web / name
        if file.suffix in ('.js', '.wasm', '.pck'):
            data = file.read_bytes()
            compressed = gzip.compress(data, compresslevel=9, mtime=0)
            file.with_name(file.name + '.gz').write_bytes(compressed)
            sizes[name] = {'bytes': len(data), 'gzip_bytes': len(compressed)}
    # The loader now references versioned files exclusively. Keep no duplicate
    # unversioned package/engine in the image or accessible under stale URLs.
    for old in names:
        (web / old).unlink()
    return sizes


if __name__ == '__main__':
    print(json.dumps(prepare(Path(sys.argv[1])), indent=2))
