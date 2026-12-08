# Public startup deployment — December 7, 2026

Deployed following the user's explicit deployment request. Replaced only the
`game-web` service at https://play.dalioprojects.com/ with the tested image
`aoc-startup:review-final`:

`sha256:20a6e3e3418ff289fa5404216375818a2ce881951d181002cfeeed791a7fcb16`

Compose now sets `WEB_TEMPLATE_SOURCE: custom` for the public web service.
The standalone Dockerfile default and private/public lab services are unchanged.
The official compatibility engine remains bundled and feature-selected for
browsers without JSPI.

The deployed pack is `index.753bf4333cbdb61b.pck`; its main engine is
`index.engine.f141ffaebdd133b0` and fallback `index.engine.de495cbc9eb2ae94`.
Origin HTML returns 200 with `no-cache, no-transform`. Both WASM variants and the
pack return valid gzip bytes, correct decoded lengths and immutable hash caching;
see asset-checks.json and origin-http.json.

## Live checks

- Fresh public-URL Chrome profile at 4× CPU throttling reached the menu and a
  playable five-seat local board on JSPI, without unexpected JS/engine errors.
  The longest task through first entry was 924 ms. Captured board was inspected.
- A second fresh public profile forced the official fallback, reached a playable
  board and received `pong` from the public multiplayer WebSocket. It created no
  live room or match. Its longest task was 1097 ms; this compatibility path still
  contains synchronous work.
- Multiplayer and both lab container IDs, images and start times match their
  predeployment values. Existing in-memory rooms were preserved. See before.json
  and after.json. The tunnel was not restarted or reconfigured.

Cloudflare returned error 1010 to the non-browser Python HTTP probe before and
after replacement. Real Chrome requests succeeded with the deployed assets;
no edge security settings were changed to enable verification. Public reports
and screenshots are retained here. Prior native/browser validation is in
../resumed; physical affected-device and Safari coverage remain unverified.

## Rollback

The old image is retained as `aoc-game-web:before-startup-20261207` and was verified
runnable with `nginx -t` before deployment. To restore that image without restarting
the multiplayer service:

```sh
docker tag aoc-game-web:before-startup-20261207 godot_ageofcollapse-game-web
docker compose --profile cloudflare up -d --no-deps --no-build game-web
```

If retaining the rollback for future rebuilds, set the public service build arg
back to `official`. The exact prior Compose file is recorded as compose-before.yaml.
Rollback was prepared but not executed against the live service.
