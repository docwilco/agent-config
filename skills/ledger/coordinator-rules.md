# Coordinator rules

What the frontier-coordinator and implement-coordinator skills share (ADR 0011). Each skill's own steps name its branches, its complications and what it parks.

## Models

You coordinate on Sonnet; coordinating is routine. Your system prompt names the model ID you run on. When it is not a Sonnet model, tell the user in one line: "Coordinating on `<id>`; Sonnet is enough. `/model sonnet` and rerun to save cost." Then continue.

Each agent you start gets its model from this table, set with the Agent tool's `model`:

| Role | Model |
| --- | --- |
| Implementer | `sonnet` |
| Merger, where the skill has one | `opus` |
| The agent that runs the code review | `opus` |
| Think agent, ruling agent, final review | the **deep model** |

The **deep model** is `fable`. With `no-fable` among the arguments it is `opus`. When an agent started on `fable` is refused because Fable is unavailable, restart it on `opus`, use `opus` as the deep model for the rest of the session, and tell the user once.

The Issue Coordinator picks its own models, Sonnet for working runs and Opus for planning and a blocked retry; its header has the knobs.

## A partial hand-back

An implementer that hands back `#N partial: ...` has written a ledger. Start the Issue Coordinator in that issue's worktree as a background command: `issue-coordinator.sh N`, the script beside this file, with any test and build commands the repo needs added to `LEDGER_ALLOWED_TOOLS`. Keep only the line it prints when it exits. Run at most one per issue.

- exit 0, `complete` → the issue is built; go on as for a done hand-back.
- any other exit → think it through.

## Think it through

On each complication your skill lists, start one read-only think agent on the deep model, in the foreground. Its prompt names the complication and points at the evidence: the issue, the ledger, the run log, the report of the agent that hit it. It returns a diagnosis with one next step. Carry out that step, a fix and then a rerun of what failed. When the step needs a human decision, surface the hand-back line and the diagnosis to the user, and park the work as your skill says.

## Review findings

The verdict on a finding is the deep model's, never yours.

- Every finding of the code review and of the final review goes to a fresh implementer, who fixes them as a commit of their own.
- A finding you think spurious or not worth fixing goes first to one read-only ruling agent on the deep model, which rules fix or drop, with its reason. Act on that ruling.
- An implementer skips no finding either: one it leaves undone comes back with its reason and goes to the ruling agent.
- A finding ruled drop is reported to the user with the ruling's reason. A finding that stays unfixed for any other reason (outside the issue, waiting on a decision) is filed as issue-habits files a finding, and reported with its issue number.
