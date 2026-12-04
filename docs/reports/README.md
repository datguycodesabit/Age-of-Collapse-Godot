# Engineering reports

The [December 3 Testing and Evaluation report](2026-12-03-testing-and-evaluation.md)
answers the three testing rubric categories with a new 4,800-game controlled
study and historical design evidence. Its [appendix](2026-12-03-testing-and-evaluation-appendix.md)
contains the methods, complete tables, uncertainty estimates, inspected versions,
and links to raw data and successful validation logs.

The [engineering report evidence packet](2026-12-02-engineering-report-evidence-packet.md)
focuses on physical game-design changes and balancing variables under the
ENGR 1200 grading categories: board sites, decks, Energy, equipment, combat
and collapse. It includes before/after results, selected and rejected changes,
and evidence gaps. The earlier software and full-history collection is retained
as a [supporting appendix](2026-12-02-software-and-project-history-evidence-appendix.md).

Use [the reusable prompt](prompts/chat-engineering-report.md) to turn a specific
chat into one comprehensive engineering handoff document.

1. Open the chat whose work you want summarized.
2. Copy the contents of `prompts/chat-engineering-report.md` into that chat and send it.
3. The agent reviews the available history and relevant evidence, then saves one
   report as `docs/reports/YYYY-MM-DD-<short-chat-topic>-engineering-report.md`.
4. Open the returned file link and review its source-coverage limitations before
   sharing it with an engineer.

Run this in the source chat: saving a prompt here does not automatically load
other chats or provide access to missing history. If file writing is unavailable,
the agent returns the Markdown in the chat for you to save.

Each invocation creates a dated report. If the filename already exists, the
agent adds a numeric suffix instead of overwriting an earlier report. Reports
are historical handoffs; they do not replace the versioned GDD, approve proposed
rules, or update project status automatically. Review generated reports for
sensitive information before sharing them.
