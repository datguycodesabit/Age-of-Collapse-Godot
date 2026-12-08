# Startup web template

**Public web deployment: December 7, 2026.** The user authorized deployment of
the tested candidate. See [deployment evidence](../../outputs/startup_checkpoint_20261207/deployment/README.md)
and [browser verification](../../outputs/startup_checkpoint_20261207/resumed/README.md).
`compose.yaml` selects the custom template for `game-web`; other exports remain
opt-in.

The default Docker export uses the official Godot 4.7.2 template. The custom
candidate is opt-in: `docker build --build-arg WEB_TEMPLATE_SOURCE=custom
--target public-game -t aoc-startup:staged-custom .`. This builds an image;
it does not restart the public game or multiplayer service.

## What the patch changes

- Submit both shader stages and link before checking status. With
  `KHR_parallel_shader_compile`, poll completion while yielding to the browser.
  Without the extension, yield before the remaining synchronous status check.
- Use native WebAssembly promise integration (JSPI) to suspend the native stack.
  A promise-aware animation-frame driver awaits each native tick, preventing
  overlapping frames during first menu, board and combat shader work.
- Honor class-registration yield checkpoints and split initial script parsing,
  analysis and compilation. These startup yields become no-ops after boot.
- Deliver browser scene callbacks through the native message queue in FIFO
  order. This prevents renderer reentrancy during shader waits and preserves
  mouse press/release order. The game does not depend on pointer-lock/fullscreen
  activation inside these deferred scene callbacks; audio resume stays immediate.
- Remove the redundant main-thread frame delay: the web callback already
  enforces the game's FPS cap. This avoids a nanosleep busy wait in browsers.
- Keep compile/link diagnostics and resource cleanup. Stop polling on lost
  graphics contexts; the HTML shell pauses the scene and provides Retry.

This remains a single-threaded Compatibility template with the same lights,
MSAA and gameplay. No isolation headers are required. Packaging bundles the
original official template as a separately hashed fallback. The shell selects
it before loading an engine when `WebAssembly.Suspending`/`promising` are absent.
Only the selected engine is downloaded; both use the same game pack and saves.
The original Asyncify prototype was rejected for compiler limits and excessive
startup overhead. No whole-engine instrumentation is included in this template.

## Rebuild

Build dependencies are Emscripten **4.0.11** (SDK release
`7033fec38817ec01909b044ea0193ddd5057255c`), SCons **4.8.1**, Python 3 and
`patch`. These are development tools, not application runtime dependencies.
`wasm-opt` is bundled with Emscripten. The source is Godot commit
`ed1daf0bf001b61586d9930840f2f1394092c079`, tag `4.7.2-stable`.
The builder verifies the complete source archive SHA-256 before extraction.

Get the SDK from
[emsdk 4.0.11](https://github.com/emscripten-core/emsdk/archive/refs/tags/4.0.11.tar.gz).
Its archive SHA-256 is
`058f97f3d408e6438c0128de63fc83b085a1a1c8f8e2ef992edee01281af9546`.
Run `./emsdk install 4.0.11`, `./emsdk activate 4.0.11` and source
`./emsdk_env.sh`. Install `scons==4.8.1` in a temporary Python virtual environment
and put that environment's `bin` on PATH. From the repository root:

```sh
python3 tools/web_engine/build.py --work-dir /tmp/aoc-web-engine-build --output-dir builds/web-engine --jobs 6
```

Use a fresh work directory after changing `startup.patch`. Do not edit extracted
source directly. The builder creates the template, Godot/third-party license
notices and a manifest recording the source revision, tools, patch, JSPI exports, postpasses
and artifact checksum. A matching `godot.symbols` file is retained for diagnostics;
names are stripped from the distributed WASM. Build outputs stay in ignored `builds/`. Docker validates
the manifest against the pinned engine, current patch and template bytes.
Default/rollback builds omit `--build-arg WEB_TEMPLATE_SOURCE=custom`.

## Acceptance and diagnostics

Run `sh tools/validate.sh` (Node.js is required for shell-controller tests),
then test the exported image, not only the native editor. The dependency-free
browser tracer requires Node.js 22+ and Chrome; set `CHROME_BIN` when needed:

```sh
node tools/trace_web_startup.cjs --url http://127.0.0.1:8795/ --runs 5 --output /tmp/aoc-candidate
node tools/trace_web_startup.cjs --url http://127.0.0.1:8795/ --runs 1 --cpu 4 --output /tmp/aoc-candidate-slow
```

Each run gets a separate disposable Chrome profile; cold/warm visits share only
that run's profile. The tracer records readiness, long tasks, heartbeat gaps,
resource transfers and errors. `--profile`, `--no-worker`, `--no-webgl`,
`--block-engine`, `--block-wasm`, `--play`, `--lose-context` and `--retry` support focused
checks. Keep baseline/candidate measurements sequential and avoid benchmarking
while a compiler is saturating the CPU. Headless tests cannot reproduce the
browser's actual Wait/Exit dialog or establish performance on other hardware.

Require actual successful startup, inspected menu/board/combat captures, no
unexpected script/engine errors, and fresh-profile Chrome/Firefox checks.
Exercise extension-unavailable fallback, failed assets, retry, late readiness,
context loss, save/load, local play and online reconnect. Report Safari or
physical-device coverage honestly when unavailable. Target no application task
above one second during supported asynchronous startup; driver calls can still
block individually. Record remaining limitations and withhold promotion if
acceptance fails. See `docs/STATUS.md` for the actual evidence and release state.


First local entry and real online join checks (use distinct output directories):

```sh
node tools/trace_web_startup.cjs --url http://127.0.0.1:8809/ --runs 3 --cold-only --cpu 4 --play --combat-roll --save-fixture tests/fixtures/web_startup_combat.json --strict --max-task-ms 1000 --output /tmp/aoc-first-local
node tools/trace_web_online_startup.cjs --url http://127.0.0.1:8809/ --server ws://127.0.0.1:8808 --cpu 4 --max-task-ms 1000 --output /tmp/aoc-first-join
```

The online helper requires an isolated dedicated server and a game nginx whose
`/multiplayer` route reaches it (Docker network alias `multiplayer`). It refuses
non-loopback origins, owns the test host, creates a two-seat room, starts when
the browser joins through the invitation UI, and waits for a drawn online board.
It closes its own host socket and browser; stop the dedicated test services after
checking. It does not create rooms on the live service.

The save fixture is a replay-validated one-human match at seed 1, after moving to
the Zone 1 farm. Its custom deck forces a Monster and its initial Energy is 10;
these are fixture settings, not changes to default rules. `--strict` rejects
runtime errors; `--max-task-ms` includes first match entry as well as the menu.
`--no-jspi`, `--no-parallel` and `--no-worker` exercise fallback paths. Captures
use the compositor surface; view capture can fail independently of WebGL play.
Inspect board/combat/roll images as well as the machine-readable reports.
