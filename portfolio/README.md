# Game development portfolio

Preview the static site locally with Docker:

```sh
docker compose -f portfolio/compose.yaml up -d
```

Open [localhost:8780](http://localhost:8780/). The command assumes you run it
from the Age of Collapse repository root. To stop the preview, run
`docker compose -f portfolio/compose.yaml down`.

Edit `dist/index.html` to add your name, work, or contact links. The two
images are cropped captures of the Godot project. The arena image comes
from an earlier build, as noted in its caption.

For Cloudflare Pages, upload the contents of `dist` as a static site.
The portfolio shows localhost game and simulator links only in local
previews. Add a public game URL to the HTML after you publish the playable
build at its own address. The portfolio container serves only the static
portfolio files.
