#!/bin/sh
set -eu

cd "$(CDPATH= cd -- "$(dirname -- "$0")/../.." && pwd)"
umask 077
mkdir -p .secrets

python3 - <<'PY'
import getpass
import os
import re
import shlex
import stat
from pathlib import Path

path = Path(".secrets/cloudflare-tunnel-token")
if path.exists():
    meta = path.lstat()
    if not stat.S_ISREG(meta.st_mode) or meta.st_uid != os.getuid() or meta.st_mode & 0o077:
        raise SystemExit("The existing tunnel token file must belong to you and have mode 600.")
else:
    pasted = getpass.getpass("Paste the Cloudflare Docker install command or tunnel token (hidden): ")
    try:
        arguments = shlex.split(pasted)
        if len(arguments) == 1:
            token = arguments[0]
        elif "--token" in arguments and arguments[:2] == ["docker", "run"]:
            token = arguments[arguments.index("--token") + 1]
        else:
            raise ValueError
        if not re.fullmatch(r"[A-Za-z0-9_+/=-]{40,4096}", token):
            raise ValueError
    except (IndexError, ValueError):
        raise SystemExit("No tunnel token found. Copy the Docker command from the tunnel's Install and Run panel.")
    fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL | os.O_NOFOLLOW, 0o600)
    with os.fdopen(fd, "w") as output:
        output.write(token)
PY

AOC_TUNNEL_FILE_UID="$(id -u)" AOC_TUNNEL_FILE_GID="$(id -g)" \
    docker compose --profile cloudflare --profile tunnel up -d game-web lab-public cloudflared
