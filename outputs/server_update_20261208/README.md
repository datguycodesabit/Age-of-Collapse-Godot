# Multiplayer server update — December 8, 2026

User requested updating the stale server after the deployment audit.
Built the existing multiplayer target with `WEB_TEMPLATE_SOURCE=custom`
from current source, then replaced only `multiplayer` with `--no-deps --no-build`.
No game/lab/tunnel container was recreated; prior server rooms ended on restart.

New image: `sha256:a027821c6872946f4f57889e6282a439f5d661f4d5ea55593a347af881c5dca2`.
Previous image: `sha256:6c08cfeb78400389624fb4bc28da8bc70e17efe91cebfc09c95092fee89dc119`.
Previous image retained as `aoc-multiplayer:before-defaults-20261208`.

## Verification

- Current monster HP/all 54 attacks and boss defaults checked from actual
  newly created rooms by `tests/test_online_transport.gd`.
- Candidate on localhost:18790 passed complete two-/five-player matches,
  reconnect and rejected-command checks before replacement.
- Public `wss://play.dalioprojects.com/multiplayer` passed the same checks.
- Full pinned `sh tools/validate.sh` passed, including reference stats and saves.
- Temporary candidate container removed after acceptance.
- The full lab's embedded game remains its older build; this release updates
  only the authoritative multiplayer server.

Logs: `build.log`, `validation.log`, `candidate-transport.log`, `public-transport.log`.

## Rollback

This also ends live rooms:

```sh
docker tag aoc-multiplayer:before-defaults-20261208 godot_ageofcollapse-multiplayer
docker compose --profile cloudflare up -d --no-build --no-deps multiplayer
```
