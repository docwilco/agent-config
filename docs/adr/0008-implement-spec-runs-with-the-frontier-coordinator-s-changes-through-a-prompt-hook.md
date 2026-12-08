# implement-spec runs with the frontier coordinator's changes, reached through a prompt hook

On 2026-11-05 the operator brought in two skills from a zip: `ledger` and `frontier-coordinator`.
- `ledger` keeps an issue's plan, tasks and notes in the issue body, so work survives across fresh runs. `issue-coordinator.sh` drives headless ledger runs on one issue.
- `frontier-coordinator` runs Matt Pocock's `implement-spec` and hands any ticket that outgrows one context to an Issue Coordinator.

The operator asked for these changes on top of the zip.

**Models by role.** Most of the coordinating is routine, so the coordinator runs on Sonnet. Implementers and ledger working runs are Sonnet too. The merger and the code review run on Opus. Two jobs go to the **Deep model**:
- the **Think agent**, started when a complication arises: an Issue Coordinator exit other than 0, a branch that will not land, an implementer with no hand-back, or tickets that contradict each other;
- the final review of the whole integration branch against the spec.

The Deep model is Fable. It is Opus when the operator passes `no-fable`, and for the rest of the session once a Fable agent is refused. The skill frontmatter's `model: sonnet` applies only when the skill itself is typed. A hook's input names no model. So the coordinator reads its model ID from its system prompt and warns once when that model is not Sonnet.

**The operator's git habits.**
- No push anywhere: the operator pushes by hand. The ledger runs have `git push` disallowed, and implement-spec's integration branch stays local with no PR.
- Every merge is a rebase. A branch catches up by rebasing onto its base and lands on it by fast-forward. The same day, the global file's rule was widened from main to every branch.
- A ledger hand-off commits unfinished work as `wip:` with `--no-verify`, since the project's pre-commit **Hook** would fail on it. The global file names it as the one commit that skips the Hook.

**The trigger.** implement-spec stays upstream, read from the installed plugin, and the operator types `/implement-spec` as before. A **Prompt hook**, a `UserPromptSubmit` command in `~/.claude/settings.json`, sees the typed prompt. When the prompt starts with `/implement-spec`, the hook points the agent at `frontier-coordinator/SKILL.md`. That file wins where the two conflict. A test on 2026-11-05 confirmed that the hook's `prompt` field carries the slash command as typed. `/frontier-coordinator` still works as a direct entry: it loads implement-spec itself and gets the frontmatter's Sonnet.

## Considered options

- **Write implement-spec's steps into frontier-coordinator.** No version drift and no lookup. Rejected: the operator wants upstream implement-spec, and `/implement-spec` is the command they type.
- **A model-invoked supplement skill whose description fires on implement-spec.** This is the `grilling-form` pattern. Rejected: a description makes firing likely, not certain, and adds a line to every session's context.
- **A line in the global file.** A stronger pointer than a description, but it is paid in every session.
- **Find implement-spec with `find ~/.claude … | head -1`,** as the zip did. Rejected: it picked an unreleased synced copy ahead of the installed 1.3.1.

## Consequences

- `scripts/install.sh` now writes one entry into `~/.claude/settings.json`, beside the **Import line** of ADR 0002. It finds its entry by the hook script's name, replaces only that entry on a re-run, and leaves every other setting alone. It needs `jq`.
- The changes name implement-spec's steps by what they do, not by number, so an upstream renumbering leaves them true. An upstream change in meaning still needs a look: 1.3.1 already moved from a draft PR to an integration branch.
- A ledger's notes cite a commit by its subject line, never its hash: the Verify task's rebase rewrites hashes, and a subject survives it.
