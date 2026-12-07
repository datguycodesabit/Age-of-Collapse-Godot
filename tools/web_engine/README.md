# Startup web template

The default Docker export uses the official Godot 4.7.2 template. The custom
candidate is opt-in: `docker build --build-arg WEB_TEMPLATE_SOURCE=custom
--target public-game -t aoc-startup:staged-custom .`. This builds an image;
it does not restart the public game or multiplayer service.

## What the patch changes

- Submit both shader stages and link before checking shader status. With
  `KHR_parallel_shader_compile`, poll completion while yielding to the browser.
  Without the extension, yield before the remaining synchronous status check.
- Pause/resume the Emscripten frame scheduler around a shader wait so a second
  frame cannot enter the suspended renderer, including first board/combat use.
  Shader compile/link errors keep their diagnostics and free GPU resources.
- Enable Asyncify with its compatible JavaScript longjmp implementation.
  Retain linker names through transformation and exclude `_bind_methods` and
  global-constant/Variant registration: these only register metadata before graphics
  exists and cannot suspend. Instrumenting their huge generated bodies exceeds
  V8's local-variable limit. Renderer and runtime functions remain instrumented.
  Native Wasm longjmp crashes this Binaryen version's Asyncify pass. The builder
  checks V8 compilation explicitly; a compiler exit alone is insufficient.
- Remove the redundant main-thread frame delay: the web callback already
  enforces the game's FPS cap. This avoids a nanosleep busy wait in browsers.

This is a single-threaded Compatibility template. It needs no isolation headers,
changes no gameplay state, and retains the current renderer, lights and MSAA.
Asyncify increases engine size; compare transfer bytes and startup responsiveness
before promoting a candidate. Do not substitute an untested template into releases.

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
notices and a manifest recording the source revision, tools, patch, postpasses
and artifact checksum. Build outputs stay in ignored `builds/`. Docker validates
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
