FROM python:3.13-slim AS game
ARG TARGETARCH
ENV XDG_DATA_HOME=/godot-data
WORKDIR /project
COPY .godot-version ./
RUN apt-get update && apt-get install -y --no-install-recommends libfontconfig1 libgl1 libx11-6     && rm -rf /var/lib/apt/lists/*
RUN python - <<'PY'
import os
from pathlib import Path
from urllib.request import urlretrieve
from zipfile import ZipFile

version = Path('.godot-version').read_text().strip()
release = f'{version}-stable'
arch = {'arm64': 'arm64', 'amd64': 'x86_64'}[os.environ['TARGETARCH']]
base_url = f'https://github.com/godotengine/godot/releases/download/{release}'
editor = f'Godot_v{release}_linux.{arch}'
urlretrieve(f'{base_url}/{editor}.zip', '/tmp/editor.zip')
with ZipFile('/tmp/editor.zip') as package:
    binary = Path('/usr/local/bin/godot')
    binary.write_bytes(package.read(editor))
    binary.chmod(0o755)
urlretrieve(f'{base_url}/Godot_v{release}_export_templates.tpz', '/tmp/templates.zip')
with ZipFile('/tmp/templates.zip') as package:
    target = Path(os.environ['XDG_DATA_HOME']) / 'godot/export_templates' / f'{version}.stable'
    target.mkdir(parents=True)
    for name in ('web_nothreads_release.zip', 'version.txt'):
        (target / name).write_bytes(package.read('templates/' + name))
Path('/tmp/editor.zip').unlink()
Path('/tmp/templates.zip').unlink()
PY
COPY project.godot export_presets.cfg ./
COPY assets/ assets/
COPY game/ game/
RUN mkdir /web && godot --headless --import && godot --headless --export-release Web /web/index.html     && test -s /web/index.wasm && test -s /web/index.pck
COPY tools/package_web.py /tmp/package_web.py
RUN python /tmp/package_web.py /web

FROM nginx:alpine AS public-game
COPY deploy/cloudflare/game.conf /etc/nginx/conf.d/default.conf
COPY --from=game /web/ /usr/share/nginx/html/

FROM python:3.13-slim AS lab-base
ENV PYTHONDONTWRITEBYTECODE=1 AOC_STUDIES_DIR=/data/studies
WORKDIR /app
COPY outputs/local_web_simulator/ ./
RUN mkdir -p /data/studies && chown -R 10001:10001 /data
USER 10001:10001
EXPOSE 8765

FROM lab-base AS public-lab
EXPOSE 8782
CMD ["python", "server.py", "--bind", "0.0.0.0", "--port", "8782", "--public-simulations"]

FROM lab-base AS lab
COPY --from=game /web/ /web/
CMD ["python", "server.py", "--bind", "0.0.0.0", "--port", "8765", "--game-dir", "/web"]

FROM game AS multiplayer
EXPOSE 8790
CMD ["godot", "--headless", "--path", "/project", "--script", "res://game/network/server.gd"]
