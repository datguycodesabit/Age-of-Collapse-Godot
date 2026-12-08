"""Verify content addresses, loader references, compression and update isolation."""
import gzip
import importlib.util
import json
from pathlib import Path
import re
import tempfile
import unittest
from zipfile import ZipFile

spec = importlib.util.spec_from_file_location('package_web', Path(__file__).resolve().parents[1] / 'tools/package_web.py')
package_web = importlib.util.module_from_spec(spec)
spec.loader.exec_module(package_web)


class WebPackageTest(unittest.TestCase):
    def export(self, folder, package=b'board', wasm=b'engine', audio=b'audio', side=b'side engine'):
        config = {'executable': 'index', 'fileSizes': {'index.pck': len(package), 'index.wasm': len(wasm)}}
        (folder / 'index.html').write_text('<link rel="preload" href="index.js" as="script"><script src="index.js"></script><img src="index.png">\nconst GODOT_CONFIG = ' + json.dumps(config) + ';\n')
        for name, data in {'index.js': b'loader', 'index.wasm': wasm, 'index.pck': package, 'index.png': b'boot', 'index.audio.worklet.js': audio, 'index.audio.position.worklet.js': b'position audio', 'index.side.wasm': side}.items():
            (folder / name).write_bytes(data)
        sizes = package_web.prepare(folder)
        html = (folder / 'index.html').read_text()
        result = json.loads(re.search(r'const GODOT_CONFIG = (.*);', html)[1])
        for name in sizes:
            self.assertEqual(gzip.decompress((folder / (name + '.gz')).read_bytes()), (folder / name).read_bytes())
        for name, size in result['fileSizes'].items():
            self.assertEqual((folder / name).stat().st_size, size)
        self.assertIn('src="' + result['executable'] + '.js"', html)
        self.assertIn('href="' + result['executable'] + '.js"', html)
        self.assertTrue((folder / (result['executable'] + '.wasm')).is_file())
        self.assertTrue(result['executable'].startswith('index.'), 'The local Balance Lab serves only index.* game assets')
        for suffix in ['.audio.worklet.js', '.audio.position.worklet.js', '.side.wasm']:
            self.assertTrue((folder / (result['executable'] + suffix)).is_file())
        self.assertFalse((folder / 'index.pck').exists())
        return result

    def test_compression_and_content_addressed_updates(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            first = self.export(folder)
            second = self.export(folder, package=b'changed board')
            self.assertEqual(first['executable'], second['executable'])
            self.assertNotEqual(first['mainPack'], second['mainPack'])
            third = self.export(folder, package=b'changed board', wasm=b'new engine')
            self.assertNotEqual(second['executable'], third['executable'])
            self.assertEqual(second['mainPack'], third['mainPack'])
            fourth = self.export(folder, package=b'changed board', wasm=b'new engine', audio=b'updated audio')
            self.assertNotEqual(third['executable'], fourth['executable'])
            fifth = self.export(folder, package=b'changed board', wasm=b'new engine', audio=b'updated audio', side=b'changed side engine')
            self.assertNotEqual(fourth['executable'], fifth['executable'])
            self.assertEqual(fourth['mainPack'], fifth['mainPack'])

    def test_stock_fallback_is_versioned_and_shares_only_the_game_pack(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            template = folder / 'stock.zip'
            with ZipFile(template, 'w') as package:
                for name, data in {'godot.js': b'stock loader', 'godot.wasm': b'stock engine',
                                   'godot.audio.worklet.js': b'stock audio',
                                   'godot.audio.position.worklet.js': b'stock position'}.items():
                    package.writestr(name, data)
            config = {'executable': 'index', 'fileSizes': {'index.pck': 4, 'index.wasm': 6}}
            (folder / 'index.html').write_text('const GODOT_CONFIG = ' + json.dumps(config) + ';\nwindow.aocLoadEngine(GODOT_CONFIG);')
            for name, data in {'index.js': b'custom loader', 'index.wasm': b'custom',
                               'index.pck': b'game', 'index.png': b'boot'}.items():
                (folder / name).write_bytes(data)
            sizes = package_web.prepare(folder, template)
            html = (folder / 'index.html').read_text()
            config = json.loads(re.search(r'const GODOT_CONFIG = (.*);', html)[1])
            fallback = config['aocFallback']
            self.assertTrue(config['aocRequiresJspi'])
            self.assertFalse(fallback['aocRequiresJspi'])
            self.assertEqual(fallback['mainPack'], config['mainPack'])
            self.assertNotEqual(fallback['executable'], config['executable'])
            for name, count in fallback['fileSizes'].items():
                self.assertEqual((folder / name).stat().st_size, count)
            for name in sizes:
                self.assertEqual(gzip.decompress((folder / (name + '.gz')).read_bytes()), (folder / name).read_bytes())

    def test_rejects_already_processed_export(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            self.export(folder)
            with self.assertRaises(ValueError):
                package_web.prepare(folder)


if __name__ == '__main__':
    unittest.main()
