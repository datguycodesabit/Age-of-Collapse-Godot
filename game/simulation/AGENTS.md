# Simulation rules

- Read `docs/GDD.md` and the command contract in `docs/ARCHITECTURE.md`.
- Use RefCounted/data objects; do not reference Node3D, scene paths, UI, or physics state.
- Validate ownership, turn, action budget, targets, prerequisites, and costs before mutation.
- Reject illegal commands atomically, preserving RNG state as well as game state.
- Use stable IDs and ordered iteration for deterministic results. Do not use global random calls.
- Test phase order, production exactly once per round, two-action limits, and round-15 termination when implementing those systems.
- Tests belong in `tests/`; snapshot serialization must contain only portable data.
