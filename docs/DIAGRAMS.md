# Architecture diagrams

Purpose: compact ownership, command, phase, persistence and validation reference for coding agents. Last reviewed: **2026-11-11**. Sources: [AGENTS.md](../AGENTS.md), [GDD](GDD.md), [architecture](ARCHITECTURE.md), [implementation plan](IMPLEMENTATION_PLAN.md), [status](STATUS.md), [decisions](DECISIONS.md), [simulation instructions](../game/simulation/AGENTS.md), [presentation instructions](../game/presentation/AGENTS.md), [validation script](../tools/validate.sh). GDD is the gameplay authority; The sandbox covers map generation, terrain rendering, inspection, solo exploration, and economy. Match diagrams describe planned contracts and flows.

## Canonical glossary

- **CONFIRMED** — GDD requirement or adopted repository constraint; does not imply implementation.
- **PROPOSED** — unapproved prototype rule, interface or future implementation.
- **Simulation** — sole owner of gameplay facts; independent of scenes, input and wall-clock time.
- **Presentation** — scenes, UI, camera and animation; consumes results and requests actions.
- **GameSession** — solo command and snapshot API in `game/simulation/`. Full-match persistence is proposed.
- **GameState** — proposed portable authoritative match data, referenced by stable IDs.
- **Command** — proposed `{kind, actor_id, payload}` request, shared by humans and player AI.
- **CommandResult** — proposed `{accepted, reason_code, events, state_revision}` response.
- **Snapshot / events** — copied state / ordered completed facts; animation cannot undo them.
- **Round / player turn** — world cycle / one player's allowance of two actions.
- **World phase** — proposed neutral event followed by the common early-victory checkpoint.
- **RNG / deck order** — dedicated seeded random generator / persisted draw order and discards.
- **Definitions** — proposed versioned, immutable match definitions in `game/data/`.
- **Replay continuation** — same commands yield identical events and state within pinned engine/ruleset.

## 1. System context — [ARCHITECTURE.md](ARCHITECTURE.md#engine-and-boundaries), [DECISIONS.md](DECISIONS.md#d002--authoritative-simulation-separate-presentation)

```mermaid
flowchart LR
    subgraph boundaries["CONFIRMED · ownership"]
        U["Player / UI"] --> P["Presentation"]
        S["Authoritative simulation"] -->|copied snapshots / events| P
        T["Tests / tools"] -->|headless checks| S
    end
    subgraph future["PROPOSED · interfaces / future modules"]
        C["GameSession.submit"]
        A["game/ai/"]
        D["Persistence"]
    end
    P -->|seed request| S
    S -->|ordered MapData and surface triangles| P
    P -->|revisioned solo command| C
    A -->|same command path| C
    S -->|snapshot| A
    C --> S
    S -->|serialize| D
    D -->|validated restore| S
```

## 2. Module ownership — [ARCHITECTURE.md](ARCHITECTURE.md#engine-and-boundaries), [domain instructions](../game/simulation/AGENTS.md)

```mermaid
flowchart TB
    subgraph adopted["CONFIRMED · dependency boundaries"]
        P["game/presentation/"] -->|commands / copied results| S["game/simulation/"]
        T["tests/"] -->|headless rules / integration| S
        S -.->|FORBIDDEN: scene / UI dependency| P
    end
    subgraph planned["PROPOSED · future modules"]
        A["game/ai/"]
        D["game/data/"]
    end
    V["tools/"] -->|PROPOSED: M1 test runner| T
    V -->|CONFIRMED: import / startup| P
    A -->|CONFIRMED: commands only| S
    S -.->|FORBIDDEN: AI dependency| A
    S -->|PROPOSED: immutable definitions| D
    S -.->|FORBIDDEN: test / tool dependency| T
    S -.->|FORBIDDEN: test / tool dependency| V
```

## 3. Command lifecycle — [ARCHITECTURE.md](ARCHITECTURE.md#proposed-data-contract), [AGENTS.md](../AGENTS.md)

```mermaid
flowchart LR
    subgraph contract["PROPOSED · GameSession contract"]
        I["Input / AI intent"] --> C["Create Command"]
        C -->|actor / phase / budget / targets / costs| V{"Validate"}
        V -->|accepted| M["Atomic mutation"]
        M -->|action cost; milestone / era gates| E["CommandResult.events / snapshot"]
        E --> P["Presentation"]
        V -->|rejected| R["CommandResult.reason_code"]
        R --> P
        G["Duplicate-input guard: UNRESOLVED"] -.->|revision check OR input lock| V
    end
    subgraph invariant["CONFIRMED · invariants"]
        K["Preserve full state + RNG"]
        O["Simulation owns mutation"]
    end
    R --> K
    O --> M
```

## 4. Round and phase state machine — [GDD.md](GDD.md#round-and-action-order), [timeline](GDD.md#timeline-objectives-and-catastrophe), [DECISIONS.md D004](DECISIONS.md#d004--resolve-timing-ambiguities-explicitly)

```mermaid
stateDiagram-v2
    state "PROPOSED · setup; seed + decks; Round 1" as Setup
    state "PROPOSED · scheduled effects" as Scheduled
    state "CONFIRMED · automatic production" as Production
    state "CONFIRMED · player turn: up to 2 actions" as Turns
    state "PROPOSED · one neutral event" as Neutral
    state "PROPOSED · early-victory check" as Victory
    state "PROPOSED · rotate first player; next round" as Advance
    state "PROPOSED · catastrophe; simultaneous costs" as Catastrophe
    state "PROPOSED · survivors score" as Scoring
    state "PROPOSED · match outcome" as Outcome
    [*] --> Setup
    Setup --> Scheduled
    Scheduled --> Production: PROPOSED · before production
    Production --> Turns: PROPOSED · once for all civilizations at round start
    Turns --> Turns: PROPOSED · next player; End Turn forfeits unused actions
    Turns --> Neutral: PROPOSED · all player turns finished
    Neutral --> Victory
    Victory --> Outcome: PROPOSED · early winner; score / population / shared tie
    Victory --> Advance: PROPOSED · no early winner; round < 15
    Advance --> Scheduled
    Victory --> Catastrophe: PROPOSED · no early winner; after Round 15
    Catastrophe --> Scoring: PROPOSED · survivors exist
    Catastrophe --> Outcome: PROPOSED · no survivors = no winner
    Scoring --> Outcome: PROPOSED · score / population / shared tie
    Outcome --> [*]
    note right of Scheduled
        CONFIRMED: fixed neutral-era rounds;
        advance catastrophe warning; long seasons.
        PROPOSED: neutral eras at 6 / 11;
        season change at 8 only in two-season mode;
        reveal at start of 12: four preparation turns (12–15).
    end note
```

## 5. Persistence and deterministic replay — [ARCHITECTURE.md](ARCHITECTURE.md#determinism-and-saves), [IMPLEMENTATION_PLAN.md](IMPLEMENTATION_PLAN.md#follow-up-aoc-001--deterministic-hex-simulation)

```mermaid
flowchart LR
    subgraph invariants["CONFIRMED · deterministic state"]
        R["Seed / RNG state"]
        D["Deck order / discards"]
        X["Nodes / camera transforms / rendering state / file paths"]
    end
    subgraph future["PROPOSED · AOC-002 persistence / M1 acceptance"]
        G["GameState"] --> S["GameSession.serialize"]
        S -->|schema / ruleset; lossless RNG integers| F["Versioned portable data"]
        F --> W["Temporary file → atomic replacement"]
        W -->|versions / ownership / ranges| V{"Validate temporary state"}
        V -->|valid| L["GameSession.restore"]
        V -->|invalid| N["Reject; retain live match"]
        L --> C["Same subsequent commands"]
        C -->|pinned engine / ruleset; stable iteration| E["Identical events / final state"]
        G -->|uninterrupted play| C
    end
    R --> G
    D --> G
    X -.->|FORBIDDEN in saves| F
```

## 6. Testing and validation flow — [AOC-001](IMPLEMENTATION_PLAN.md#follow-up-aoc-001--deterministic-hex-simulation), [STATUS.md](STATUS.md#verification), [tools/validate.sh](../tools/validate.sh)

```mermaid
flowchart TB
    E["Edit"] -->|CONFIRMED: typed GDScript| G["PROPOSED: typed GDScript checks<br/>(no dedicated gate yet)"]
    G --> H["PROPOSED: headless simulation tests<br/>(no 3D scene)"]
    H --> V["CONFIRMED: sh tools/validate.sh"]
    V --> M["CONFIRMED: manual graphical checks required"]
    V --> C["Version / import / startup / map / integration"]
    V -->|bounded runner; nonzero on failure| H
    M --> Q["Selection / camera / UI scale / feedback / performance"]
    A1["Sandbox: terrain, solo commands, economy, and 15-round completion"] --> H
    subgraph acceptance["PROPOSED · AOC-001 acceptance; not implemented"]
        A["19 unique hexes; 6 center neighbors; edge counts"]
        B["Adjacent friendly / unowned move succeeds"]
        R["Reject blocked / nonadjacent / off-map / hostile moves"]
        O["Reject wrong owner / turn / exhausted budget"]
        K["Every rejection preserves full state + RNG"]
        P["Pass / round transition: one payout; reset budgets"]
    end
    A --> H
    B --> H
    R --> K
    O --> K
    K --> H
    P --> H
```

Unresolved: `docs/IMPLEMENTATION_PLAN.md` AOC-001 says passing turn and ending the round produce one payout; `docs/GDD.md` proposes payout at **round start**, after scheduled effects. The phase diagram follows GDD; acceptance wording needs reconciliation before implementation. The solo session rejects duplicate command revisions. The requested `sh/validate.sh` path does not exist; the repository command is `sh tools/validate.sh`.
