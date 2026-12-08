# Play and Balance Lab on dalioprojects.com

Live endpoints: [Dice Expedition](https://play.dalioprojects.com/) and
[public Balance Lab](https://lab.dalioprojects.com/).
The full lab is also publicly available at
[privatelab.dalioprojects.com](https://privatelab.dalioprojects.com/).

| Hostname | Cloudflare Tunnel service URL | Contents |
| --- | --- | --- |
| `play.dalioprojects.com` | `http://game-web:80` | Static Godot Web build |
| `lab.dalioprojects.com` | `http://lab-public:8782` | Public simulator and browser downloads |
| `privatelab.dalioprojects.com` | `http://age-of-collapse:8765` | Full lab, saved studies and advanced searches |

The public lab runs a separate process inside a read-only container.
Visitors can run simulations, edit a map, view replays, and download results.
The server holds results in memory for five minutes. It has no access to
the local study volume or the endpoints that create or retrieve saved
studies. The full Balance Lab and its studies are available publicly at
[privatelab.dalioprojects.com](https://privatelab.dalioprojects.com/) and locally at
[localhost:8765](http://localhost:8765/).
The full lab has no login; visitors can use its saved-study and search endpoints.
It retains the existing `studies` volume and joins both the default and
`public-edge` networks. `AOC_LAB_ORIGIN` permits its HTTPS hostname while retaining
the server's Host and same-origin checks.

## Start the local origins

From the repository root:

```sh
docker compose --profile cloudflare up -d --build
```

The public editions are available locally at [port 8781](http://localhost:8781/)
for the game and [port 8782](http://localhost:8782/) for the lab. Public runs
allow up to 100 games, five players, and 30 rounds per run. The public lab
runs one simulation at a time and has a 45-second compute deadline.

To refresh Dice Expedition at both game URLs, rebuild the two services
that serve the Web export:

```sh
docker compose --profile cloudflare up -d --build --no-deps game-web multiplayer age-of-collapse
```

The Web loader fetches the engine, its audio worklets, the game package and boot
artwork using content-hashed filenames. Public nginx serves precompressed gzip
when supported and caches hashed assets for one year as immutable. HTML stays
revalidated so a reload picks up the current loader and its matching asset hashes.
For a presentation-only release with unchanged game/server contracts, recreate
only `game-web`; this preserves the multiplayer process and existing rooms.

## Connect your Cloudflare account

1. In Cloudflare **Networking → Tunnels**, create a remotely managed
   tunnel. Add the **Published application** routes shown above. Use
   the Docker service names in the table and keep the original Host
   header on the lab route.
2. Choose Docker on the connector setup page and copy the install command.
   From the project root, run:

   ```sh
   sh deploy/cloudflare/connect.sh
   ```

   Paste the copied Cloudflare command into the hidden prompt. The script
   extracts the tunnel token, saves it in an ignored file, and starts the
   configured Docker services. The pasted command is treated as text.

   The connector joins the public origins’ Docker network and reads the
   token from a mounted file. The full lab also joins the tunnel network for its
   requested public route. Keep the token private. [Cloudflare Tunnel setup](https://developers.cloudflare.com/tunnel/get-started/)
3. Confirm the tunnel shows **Healthy**. From outside Wi-Fi, open both
   HTTPS hostnames. Verify that `/api/config` gives a 404 on the game
   and `/api/large-studies` gives a 404 on the public lab. Run a small
   simulation and download the CSV from the lab.

Neither site needs a router port forward. The Docker origins and tunnel
run on the Mac, so it must stay awake to serve them.

## Multiplayer release

Compose includes a `multiplayer` build target running the pinned Godot engine
headlessly on internal port 8790. The game origin proxies `/multiplayer` to it.
Rebuild both `game-web` and `multiplayer` when testing the online client locally.
Room data is held in memory, and restarting the service ends active rooms.
The client stores its private seat token in Godot browser user storage.
The public release was verified on 2026-11-30. Create a room from Play Online,
use Host Match Setup to choose two to five seats and configure rules and a map,
and share the invite link or code. Start becomes available when all seats are
connected. After refreshing, use Play Online → Rejoin saved seat. Before launch,
the host can release disconnected guest seats. During play, a disconnected
player's turn waits for their return.

Deploy the public game and server together when gameplay rules change.

```sh
docker compose --profile cloudflare up -d --build --no-deps game-web multiplayer
```

A web-only update can recreate `game-web` while retaining the server's rooms.
Restarting `multiplayer` ends every in-memory room. The server caps the service
at 20 rooms and 100 connections. Idle lobbies expire after 30 minutes, games
after 60 minutes without a move, and results after 15 minutes. Logs report
room/connection counts and match starts without recording seat credentials.

Run the network acceptance suite against a dedicated local server, staging, or
the deployed endpoint. It creates its own two-player and five-player test rooms,
resumes seats, verifies rejected actions, and completes matches.

```sh
/Applications/Godot.app/Contents/MacOS/Godot --headless --path . \
  --script res://tests/test_online_transport.gd -- \
  --url=wss://play.dalioprojects.com/multiplayer
```

The ordinary required validator is still `sh tools/validate.sh`. It includes
room privacy and invalid-action checks and compiles the server entry point.
