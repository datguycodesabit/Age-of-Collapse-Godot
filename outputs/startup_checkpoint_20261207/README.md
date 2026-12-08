# Startup reliability checkpoint — December 7, 2026

> Historical pause. Work resumed; see [current findings](resumed/README.md).
> The original evidence and limitations below describe the paused candidate.

Stopped at the user's request. Nothing was deployed. Temporary staging services
were stopped; the existing public game, multiplayer and private lab were retained.
The official Godot template remains the default Docker build. **Do not promote
the custom template: acceptance is incomplete and a saved-match fixture failed.**

Implemented loader changes include concurrent downloads/worker graphics probing,
rendered-menu readiness, bounded slow-start notices, Retry, engine-error handling,
and graphics-loss recovery. Recovery suppresses Godot's blocking context-loss
alert, pauses the scene and disables rendering; native regression checks verify
that this preserves serialized match/RNG state. Hashed/compressed engine assets
support a feature-selected official fallback for the opt-in JSPI candidate.

The native-promise candidate reached the menu in five fresh Chrome profiles
with cold-start tasks of 854–875 ms. It trades some total startup time for
responsiveness. Four-times CPU throttling still exceeded the one-second target:
about 3.3 seconds before engine-phase yields, and 2.24 seconds cold / 1.44 seconds
warm in the latest yield sample. This is a remaining startup issue, not a passed
acceptance gate. The actual user-reported Wait/Exit dialog was not reproduced.

Menu/first-match smoke and real graphics-loss/Retry passed for an earlier JSPI
candidate. Forced no-JSPI Chrome selected the official fallback and recovered
from context loss. Earlier Firefox menu checks passed on the official-template
loader. Final Firefox/Safari and affected physical-device checks remain undone.

A later replay-validated one-seat save fixture reached a runtime failure during
the attempted browser load/combat flow (index 1 out of bounds with count 1;
unreachable/table-index errors). The inspected saved-match-failure.png captures
the recovery screen, **not a successful combat**. Determine whether this is a
fixture/input issue, an existing one-seat presentation bug, or a custom-runtime
regression by first comparing the same fixture with the official template.

Resume from the source/patch in tools/web_engine and verification.json. The
current opt-in artifact is ignored under builds/web-engine; its manifest is
copied here. Native validation does not validate that engine. Rebuild and repeat
browser acceptance after fixing the remaining block and saved-match failure.
Original detailed traces and profiles remain under /tmp/aoc-startup-evidence.

Final repository check: `sh tools/validate.sh` completed all checks, including
three Python packaging tests and the Node startup controller suite. See
[validation.log](validation.log). These checks do not certify the custom runtime.
