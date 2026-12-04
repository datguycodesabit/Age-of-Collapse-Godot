Create one comprehensive engineering handoff report summarizing the work done in THIS chat.

Write it for an engineer who has never seen the conversation and needs to understand the work, assess its reliability, and continue it. Produce the report itself, not an outline or a plan to write it.

## Source coverage

- Review all conversation history available to you, including earlier accessible turns, tool results, supplied files, and existing summaries.
- If tools can retrieve older turns from this chat, use them and follow pagination until the accessible history has been reviewed. Keep retrieval scoped to this chat.
- State any history you cannot access or details lost through summarization. Do not claim complete coverage unless established.
- Inspect relevant project documentation and implementation where available to verify consequential claims.
- Distinguish what happened in this chat from pre-existing work and changes made elsewhere.
- Do not invent missing details or reconstruct unavailable conversation as fact.

## Deliverable

Create ONE substantial Markdown file:

`docs/reports/YYYY-MM-DD-<short-chat-topic>-engineering-report.md`

Use the current date in the user's timezone when known and a short lowercase, hyphen-separated topic. If the filename exists, add a numeric suffix (`-2`, `-3`, etc.) before `.md`; preserve earlier reports. If this location does not fit the workspace, use an appropriate writable reports directory and report the exact path. If file writing is unavailable, return the complete Markdown in the chat and state that it was not saved.

Do not change application code or update other project documents. Do not expose secrets, credentials, private keys, private seat tokens, or sensitive environment values. Redact any such values from commands and evidence.

## Content

Include the following sections, adapting their depth to the work. Mark sections that do not apply instead of inventing content.

### 1. Executive overview

Explain the original problem, intended outcome, actual result, and present completion status.

### 2. Scope and source coverage

Identify the source chat by available title and identifier, available dates, inspected evidence, coverage gaps, and the boundary between this chat's work and existing project state. Do not invent unavailable metadata.

### 3. Requirements and constraints

Separate explicit user requirements, approved decisions, working assumptions, and unapproved proposals. Preserve corrections and superseded instructions accurately.

### 4. Work completed

Organize by subsystem or objective. Explain what changed, why, and the resulting behavior. Include relevant paths, symbols, configuration, commands, and before/after examples.

### 5. Architecture and interfaces

Describe affected responsibilities, data flow, APIs, command contracts, state ownership, persistence, dependencies, and compatibility implications. Include only details relevant to the work.

### 6. Decisions and alternatives

Record consequential decisions and their rationale. Identify abandoned or superseded approaches only when they explain the final result or prevent repeated mistakes.

### 7. Verification and evidence

Record tests, checks, inspections, and measurements, with exact results when available. Distinguish checks run during this chat from checks performed while writing this report. Clearly identify failed, skipped, unavailable, or unverified checks.

Treat reported claims as reported claims until independently verified. Identify temporary evidence paths that may no longer exist. Run only non-destructive checks necessary to substantiate the report; do not deploy, restart services, or modify source files to verify historical claims.

### 8. Current state and delivery

Describe what is implemented, committed, staged, deployed, or merely proposed, using available evidence. Include relevant commits, branches, artifacts, environments, and deployment details without exposing secrets. Do not describe uncommitted work as committed or assume a local change is live.

### 9. Known issues and remaining work

Explain unresolved bugs, limitations, blockers, risks, and open decisions. Do not present suggested work as approved scope.

### 10. Engineer continuation guide

Give an ordered set of concrete next steps, relevant entry points, reproduction or validation commands, and acceptance criteria. Clearly label recommendations.

### 11. Evidence index

Collect useful file references, commits, links, artifacts, and important commands. Prefer durable references and mark unavailable evidence. Use repository-relative paths inside the report for portability, with verified line numbers where useful; distinguish local-only evidence from links a recipient can access.

## Quality rules

- Be comprehensive enough to serve as the primary handoff, with no arbitrary length limit.
- Synthesize the conversation rather than dumping a transcript.
- Preserve consequential technical detail while removing repetition.
- Reconcile contradictory statements using later explicit corrections and verified evidence; flag unresolved contradictions.
- Separate historical actions from the current state of the workspace.
- Never equate “implemented” with “tested,” or “tested” with “deployed.”
- If a detail is unknown, say so.
- Follow applicable project instructions. For Age of Collapse, preserve the authority of the versioned GDD and distinguish confirmed rules from proposals.
- Use clear headings, readable prose, and tables where they improve comparison.

Before finishing, check the report against every major objective and user correction available in the chat. Ensure unfinished work and verification gaps are visible. Confirm the file was saved, contains the complete report rather than a placeholder, and contains no exposed secrets.

Finish with a short message linking to the saved file and noting any material source-coverage limitations.
