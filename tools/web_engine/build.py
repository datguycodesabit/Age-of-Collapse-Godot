#!/usr/bin/env python3
"""Build the opt-in startup template; run inside activated Emscripten 4.0.11."""
import argparse
import hashlib
import json
from pathlib import Path
import shutil
import subprocess
import tarfile
from zipfile import ZipFile, ZIP_DEFLATED
from urllib.request import urlretrieve

VERSION = '4.7.2'
REVISION = 'ed1daf0bf001b61586d9930840f2f1394092c079'
SOURCE_SHA256 = 'e954996374cbd1cb5d72e0e3781cc537408e6ce73b010b12c6c2f308a820690a'
EMSCRIPTEN = '4.0.11'
SCONS = '4.8.1'
FLAGS = ['platform=web', 'target=template_release', 'threads=no', 'arch=wasm32',
         'use_closure_compiler=no', 'lto=none', 'optimize=size']


def sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


POSTPASSES = ['--vacuum']


def publish(source, output, cleaned_wasm):
    output.mkdir(parents=True, exist_ok=True)
    symbols = output / 'godot.symbols'
    shutil.copy2(source / 'bin/godot.web.template_release.wasm32.nothreads.js.symbols', symbols)
    artifact = output / 'web_nothreads_release.zip'
    with ZipFile(source / 'bin/godot.web.template_release.wasm32.nothreads.zip') as original:
        with ZipFile(artifact, 'w', compression=ZIP_DEFLATED, compresslevel=6) as package:
            for entry in original.infolist():
                content = cleaned_wasm.read_bytes() if entry.filename == 'godot.wasm' else original.read(entry)
                package.writestr(entry, content)
    manifest = {'godot': VERSION, 'revision': REVISION, 'source_sha256': SOURCE_SHA256,
                'emscripten': EMSCRIPTEN, 'emsdk_release': '7033fec38817ec01909b044ea0193ddd5057255c',
                'emsdk_source_sha256': '058f97f3d408e6438c0128de63fc83b085a1a1c8f8e2ef992edee01281af9546',
                'scons': SCONS, 'flags': FLAGS, 'postpasses': POSTPASSES,
                'suspension': 'JSPI', 'async_exports': ['main', 'aoc_web_tick'],
                'symbols_sha256': sha256(symbols),
                'patch_sha256': sha256(Path(__file__).with_name('startup.patch')),
                'artifact': artifact.name, 'artifact_sha256': sha256(artifact)}
    (output / 'manifest.json').write_text(json.dumps(manifest, indent=2) + '\n')
    shutil.copy2(source / 'LICENSE.txt', output / 'LICENSE.godot.txt')
    shutil.copy2(source / 'COPYRIGHT.txt', output / 'COPYRIGHT.godot.txt')
    print(json.dumps(manifest, indent=2))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--work-dir', type=Path, required=True)
    parser.add_argument('--output-dir', type=Path, required=True)
    parser.add_argument('--jobs', type=int, default=6)
    args = parser.parse_args()
    for command, version in [('emcc', EMSCRIPTEN), ('scons', SCONS)]:
        result = subprocess.check_output([command, '--version'], text=True)
        if version not in result:
            raise SystemExit(f'Expected {command} {version}: {result}')
    args.work_dir.mkdir(parents=True, exist_ok=True)
    archive = args.work_dir / 'godot.tar.gz'
    if not archive.exists():
        urlretrieve(f'https://github.com/godotengine/godot/archive/refs/tags/{VERSION}-stable.tar.gz', archive)
    if sha256(archive) != SOURCE_SHA256:
        raise SystemExit('Godot source checksum mismatch')
    source = args.work_dir / f'godot-{VERSION}-stable'
    patch = Path(__file__).with_name('startup.patch').resolve()
    marker = source / '.aoc-startup-patch'
    patch_hash = sha256(patch)
    if not source.exists():
        with tarfile.open(archive) as package:
            # The archive's full checksum is verified before extraction. Newer
            # Python versions additionally apply the restrictive data filter.
            options = {'filter': 'data'} if hasattr(tarfile, 'data_filter') else {}
            package.extractall(args.work_dir, **options)
    if not marker.exists():
        subprocess.run(['patch', '-p1', '--forward', '-i', str(patch)], cwd=source, check=True)
        marker.write_text(patch_hash)
    elif marker.read_text() != patch_hash:
        raise SystemExit('Patch changed: use a new work directory for a clean build')
    subprocess.run(['scons', *FLAGS, f'-j{args.jobs}'], cwd=source, check=True)
    cleaned = args.work_dir / 'godot.cleaned.wasm'
    wasm_opt = shutil.which('wasm-opt')
    if not wasm_opt:
        wasm_opt = str(Path(shutil.which('emcc')).resolve().parent.parent / 'bin/wasm-opt')
    if not Path(wasm_opt).is_file():
        raise SystemExit('The activated Emscripten SDK must include wasm-opt')
    subprocess.run([wasm_opt, str(source / 'bin/godot.web.template_release.wasm32.nothreads.wasm'),
                    '--all-features', *POSTPASSES, '-o', str(cleaned)], check=True)
    # Check the browser engine's function/local limits, not just wasm-opt's validator.
    subprocess.run(['node', '-e', "const fs=require('fs');WebAssembly.compile(fs.readFileSync(process.argv[1])).then(()=>console.log('PASS: V8 compiles custom template')).catch(e=>{console.error(e);process.exitCode=1});", str(cleaned)], check=True)
    publish(source, args.output_dir, cleaned)


if __name__ == '__main__':
    main()
