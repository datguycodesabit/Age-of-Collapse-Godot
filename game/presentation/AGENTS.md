# Presentation rules

- Read `docs/ARCHITECTURE.md` before connecting UI or scene nodes to rules.
- Render snapshots and animate returned events; submit commands for all gameplay changes.
- A canceled animation, disabled rendering, or different frame rate must not change game outcomes.
- Keep selected tile, camera, and hover state separate from authoritative match state.
- Show rejection reasons and remaining actions clearly. Do not infer legal moves from visuals alone.
- Test camera, selection, UI scale, and feedback manually; headless startup does not validate visuals.
