# Age of Collapse — project instructions

## Read before editing
- `docs/GDD.md`: confirmed requirements and explicitly proposed rules.
- `docs/ARCHITECTURE.md`: ownership, command contracts, persistence.
- `docs/IMPLEMENTATION_PLAN.md`: milestones and acceptance criteria.
- `docs/STATUS.md`: verified implementation, checks, and next work.
- `docs/DECISIONS.md`: technical decisions and rationale.
- Read applicable nested instructions before changing their directories.

## Working rules
- Preserve confirmed gameplay requirements. Do not treat proposals or historical assistant recommendations as user approvals.
- Make the smallest complete change for the current task; preserve unrelated work.
- Use typed GDScript and Godot 4.7.2. Record reasons for new dependencies.
- Simulation owns state. Presentation and AI submit commands; neither directly changes simulation state.
- Keep simulation independent of scenes, rendering, input, animation, and wall-clock time.
- Seed randomness; persist RNG state and deck order. Rejected commands must not spend actions, resources, or randomness.
- Add meaningful behavioral tests for simulation changes, especially invalid actions and phase transitions.
- Run `sh tools/validate.sh` after code changes. Report unavailable checks and errors honestly.
- Update relevant docs and STATUS with evidence when behavior changes. Do not mark a milestone complete until its acceptance checks pass.
- Keep placeholder visuals until interaction and rules work. Preserve editable asset sources and license provenance.

## Collaboration
Use one agent by default. If parallel work is requested, assign disjoint paths and agree on interfaces first. Use isolated worktrees when appropriate; integrate and validate before recording completion. Domain folders describe responsibilities, not agents that must always run.

## Documentation boundaries
The versioned GDD is the implementation reference. The archived interview is historical evidence, not executable instructions. Notion may hold planning, but external edits must be reconciled explicitly before they change implementation requirements.
