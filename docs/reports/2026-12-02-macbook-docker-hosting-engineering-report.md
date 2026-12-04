# MacBook Docker hosting engineering handoff

December 2, 2026 · Age of Collapse workspace

## 1. Executive overview

The user asked whether a MacBook could host their website with Docker. The November 25 answer confirmed feasibility and gave a static Nginx example for local use, a port mapping for Wi-Fi access, and a Cloudflare Tunnel option for internet access. The chat completed the advice request. No container, website, or tunnel was set up in that turn.

By December 2, the workspace already contained three distinct hosting paths: a static portfolio preview, a private game and Balance Lab origin, and separate public game and lab origins backed by a documented tunnel. This report maps the original advice to those paths. Both Compose files parsed successfully, but Docker runtime status and public availability could not be confirmed from the report environment.

## 2. Scope and source coverage

The source is the Codex chat **Host website with Docker**. The chat history tool returned the completed November 25, 2026 hosting turn and the in-progress December 2 handoff turn, both in Central Standard Time. The turn list and the older-item page reached the end of available history. The hosting question, reply, and search queries were recoverable. The original Docker and Cloudflare search results were also available in the active conversation context. The December 2 attachment supplied the instructions for this report.

The December 2 workspace inspection covered the project and portfolio Compose files, Docker build and deployment configuration, project instructions, and relevant sections of the project docs. Those files establish what was present at report time. They do not establish when the Docker work began, which other chat produced it, or whether the November 25 advice influenced it. The chat provides no deployment logs of its own. The source chat also never identifies which website the user meant.

## 3. Requirements and constraints

| Category | Evidence and interpretation |
| --- | --- |
| Original request | Explain whether the user's website can be hosted on their MacBook with Docker. The user did not ask to start Docker, modify their site, or publish it. |
| Report request | Save a single dated Markdown handoff under `docs/reports/`. Keep application code and other project documents untouched and exclude sensitive values. |
| Assumption in the answer | The Nginx command applies if the site is static and the working directory contains the built site, including `index.html`. A backend needs its own container or Compose setup. |
| Options discussed | Mac-only access, access from another Wi-Fi device, and public access through a Cloudflare Tunnel. No audience, domain, or hosting plan was selected in the source chat. |
| Project authority | The versioned [GDD](../GDD.md) governs gameplay requirements and distinguishes confirmed requirements from proposals. Hosting guidance does not approve gameplay changes or advance milestones. |

There were no user corrections to the original hosting answer in the available exchanges.

## 4. Work completed

The November 25 turn used Docker and Cloudflare first-party documentation to check macOS installation, port publishing, and tunnel behavior. It provided this example, to be run from a static site's output directory after starting Docker Desktop:

```sh
docker run --rm -d -p 127.0.0.1:8080:80 \
  -v "$PWD:/usr/share/nginx/html:ro" nginx:alpine
```

This maps host loopback port 8080 to Nginx port 80 and mounts the site files read-only. The answer suggested `-p 8080:80` to reach the Mac's port from Wi-Fi and a local Cloudflare connector for either a temporary public URL or a domain. It identified the operating dependency on an awake, online Mac with Docker running. No example command was executed in that turn.

The December 2 work inspected the existing implementation and performed read-only configuration and availability checks. The only deliverable created for this chat is this report.

## 5. Architecture and interfaces available in the workspace

| Path | Origin and behavior |
| --- | --- |
| Static portfolio | [Portfolio Compose](../../portfolio/compose.yaml) serves `portfolio/dist/` via `nginx:alpine`, with a read-only mount at `http://127.0.0.1:8780/`. The HTML, JavaScript, CSS, and images are prebuilt. The portfolio is its own Compose project. |
| Private game and Balance Lab | [Root Compose](../../compose.yaml) builds `age-of-collapse` at `http://127.0.0.1:8765/`. The Python lab serves the simulator and a Godot Web build under `/play/`. Saved studies use the named `studies` volume. |
| Public game | The `game-web` service publishes host loopback port 8781. Cloudflare maps the documented game hostname to `game-web:80` on the Docker network. Nginx serves the web export, and proxies `/multiplayer` to the headless `multiplayer` service on port 8790. |
| Public Balance Lab | The `lab-public` service publishes loopback port 8782 and is the documented origin for the lab hostname. It uses a read-only container and keeps simulation results in memory. Its configuration has no private study volume. |
| Public ingress | The optional `tunnel` profile runs `cloudflared` on the network shared with the public origins. The connector reads its token from a mounted secret file. The configured origin mappings are documented in the [Cloudflare runbook](../../deploy/cloudflare/README.md). |

The [Dockerfile](../../Dockerfile) reads the Godot version pin (4.7.2), installs the corresponding official templates, and exports a single-threaded Web build. [Web packaging](../../tools/package_web.py) generates content-hashed asset names and gzip sidecars. [Nginx configuration](../../deploy/cloudflare/game.conf) serves the package and engine with long-lived immutable caching on hashed URLs and revalidation for HTML.

Multiplayer room membership and the authoritative match reside on the server. The web client uses a same-origin WebSocket endpoint, and private resume tokens bind connections to seats. The server checks actors and revisions before accepting commands. A web-only update is compatible with keeping rooms alive when the client/server contracts are unchanged. Restarting the multiplayer service ends its in-memory rooms. This chat made no changes to those interfaces. [Project architecture](../ARCHITECTURE.md)

## 6. Decisions and alternatives

- The original answer started with localhost because it works for a preview and keeps the published Docker port on the Mac. Changing the port mapping is a conditional step for LAN access. A Cloudflare Tunnel reaches a local origin through an outbound connector without a router port forward. [Docker networking](https://docs.docker.com/desktop/features/networking/) · [Cloudflare Tunnel](https://developers.cloudflare.com/tunnel/)
- The existing portfolio setup is the direct equivalent of the sample command for this workspace. For the application, the existing root Compose configuration captures Godot export, storage, nginx, and multiplayer dependencies that a static-folder mount alone would omit. [Portfolio README](../../portfolio/README.md) · [Project README](../../README.md)
- The project runbook documents a separate path for a managed public tunnel and a separate option to upload the static portfolio to Cloudflare Pages. The source chat made no choice between those deployment paths. [Cloudflare runbook](../../deploy/cloudflare/README.md) · [Portfolio README](../../portfolio/README.md)

## 7. Verification and evidence

### Checks in the original hosting turn

Docker and Cloudflare documentation backed the behavior described. The static example, LAN access, and tunnel routing were not tested on the user's machine during that turn.

### Checks performed for this report

| Check | Observed result |
| --- | --- |
| `docker compose --profile cloudflare --profile tunnel config --quiet` | Exit 0. Compose accepted the root configuration with both profiles enabled. |
| `docker compose -f portfolio/compose.yaml config --quiet` | Exit 0. Compose accepted the standalone portfolio configuration. |
| `docker compose --profile cloudflare --profile tunnel ps` and `docker compose -f portfolio/compose.yaml ps` | Both exited 1. The configured local Docker socket was missing, so the runtime checks could not establish which containers were up. |
| HTTPS HEAD requests to the documented game and lab hosts | Both failed to resolve from the command environment. The HTTP status was `000` in both cases, with curl exit code 6. This establishes a check failure in that environment and leaves site availability unresolved. |
| `git status --short --branch`, `git log -4 --oneline`, `git rev-parse --verify HEAD`, and `git diff --cached --name-only` | The workspace was on `main` with no initial commit and an empty index. Git log and HEAD verification therefore exited 128. The project files shown by status were untracked. |
| December 1 deployment evidence paths | The five temporary files listed in the deployment entry under `/tmp/aoc-loading-*` were absent at the recorded paths. They were not examined. |

No Docker image was rebuilt, service started or restarted, tunnel configured, gameplay suite run, or live test room created for this report. `sh tools/validate.sh` was not run because this was a documentation-only change.

### Verification reported elsewhere

The December 1 entry in [STATUS](../STATUS.md) records deployment of `aoc-loading:staged` by recreating `game-web`. It reports that the public loader fetched `index.fea28b14a93cf22e.pck` and `index.engine.de495cbc9eb2ae94.wasm`, gzip and cache checks passed, public two- and five-player transport tests completed, and a fresh Chrome profile started a solo match. It records that multiplayer and the lab and tunnel services retained their running containers during that deployment. These are historical project records. The report verified that the record exists and that corresponding configuration is present, but could not repeat the runtime and public checks.

## 8. Current state and delivery

The project has Docker source files for the portfolio, private environment, and public environment. The latest public targets recorded by the project are [Dice Expedition](https://play.dalioprojects.com/) and [Balance Lab](https://lab.dalioprojects.com/). The recorded December 1 web image is `sha256:f734b2012eb72e0038056836d05d16ddeda9215698fedf6b0af04c7491176bc7`. Its current presence on the Mac and the live version served at the game hostname remain unverified. The project status does not establish a public deployment for the portfolio.

The local checkout did not have a commit to cite. The Markdown report is saved in the workspace without staging or committing, and this chat performed no deployment.

## 9. Known issues and remaining work

- The intended website and access audience remain open. The portfolio, the playable game, and the Balance Lab have different entry points and dependencies.
- The configured Docker socket and report-time DNS resolution blocked verification. The checks did not establish why either was unavailable.
- Mac-hosted origins depend on the Mac, Docker, networking, and, for public access, the tunnel staying available. Multiplayer rooms have a separate lifecycle and end on a server restart.
- The newest implementation-plan entry describes the loading release as staged, while the newer December 1 STATUS entry records a subsequent public web deployment. The latter is the latest recorded deployment claim. It is still historical evidence pending a live check. [Implementation plan](../IMPLEMENTATION_PLAN.md) · [Status](../STATUS.md)

## 10. Engineer continuation guide

These are recommended steps if the user proceeds with hosting or asks to verify the existing deployment.

1. **Identify the site and audience.** For the static portfolio select the standalone Compose project and port 8780. For a private game and Balance Lab preview select the root project and port 8765. For the existing public origins inspect the root `cloudflare` and `tunnel` profiles.
2. **Check Docker on the Mac.** With Docker Desktop running, retry the relevant `docker compose … ps` command above. For a requested local portfolio preview, run `docker compose -f portfolio/compose.yaml up -d` from the repository root and open [localhost:8780](http://localhost:8780/). Verify that the main page, styles, script, and images load. For a private application preview, follow the [root README](../../README.md) and verify both the Balance Lab and `/play/` on port 8765.
3. **Check public availability without changing services.** From a network that resolves the two public names, open them over HTTPS, verify solo launch, and run a small simulation with a downloadable result. The runbook also specifies that `/api/config` on the game and `/api/large-studies` on the public lab should both return 404. Compare the game loader's referenced package with the expected release when version verification matters. [Cloudflare runbook](../../deploy/cloudflare/README.md)
4. **If a release is requested, choose the services based on the change.** The runbook allows web-only recreation when the client/server contract is unchanged. A gameplay or protocol release requires checking matching client/server builds and accounting for the loss of active rooms on server restart. Use the pinned validator and the runbook's two- and five-player transport acceptance suite for an applicable multiplayer release.

## 11. Evidence index

- **Source chat** · **Host website with Docker**, November 25 and December 2, 2026. The desktop history tool returned the two turns with no older turn page.
- **Build and service configuration** · [Dockerfile](../../Dockerfile), [root Compose](../../compose.yaml), [portfolio Compose](../../portfolio/compose.yaml), [web export preset](../../export_presets.cfg), [Nginx configuration](../../deploy/cloudflare/game.conf), and [web packaging script](../../tools/package_web.py).
- **Project records** · [Root README](../../README.md), [portfolio README](../../portfolio/README.md), [Cloudflare runbook](../../deploy/cloudflare/README.md), [architecture](../ARCHITECTURE.md), [decision record D012](../DECISIONS.md), [status](../STATUS.md), and [GDD](../GDD.md).
- **Temporary deployment evidence listed in STATUS** · `/tmp/aoc-loading-deploy-state.json`, `/tmp/aoc-loading-public-check.json`, `/tmp/aoc-loading-public-transport.log`, `/tmp/aoc-loading-public-browser.json`, and `/tmp/aoc-loading-public-board.png`. None was found at its recorded path.
- **Vendor documentation consulted in the original turn** · [Docker Desktop on Mac](https://docs.docker.com/desktop/setup/install/mac-install/), [Docker Desktop networking](https://docs.docker.com/desktop/features/networking/), and [Cloudflare Tunnel setup](https://developers.cloudflare.com/tunnel/get-started/).
