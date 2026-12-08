# implement runs with the implement coordinator's changes, reached through a prompt hook

On 2026-11-13 the operator asked for `/implement` to work the way `/implement-spec` does since ADR 0008: the lesser models do the work, the higher models review, and the ledger takes over when a context runs out. All of it for one issue, with no sub-issues needed.

**The skill.** `implement-coordinator` changes Matt Pocock's `implement` as `frontier-coordinator` changes `implement-spec`. The session that typed `/implement` becomes the **Implement Coordinator** and builds nothing itself.

- **Models by role.** The coordinator and the implementer are Sonnet. The code review runs on Opus. The **Think agent** and the final review against the issue run on the **Deep model**, with the `no-fable` fallback of ADR 0008.
- **The issue branch.** The implementer works on `issue-<N>-<short-name>` in a worktree, cut from the branch the session started on. implement's "commit to the current branch" becomes the landing: a rebase onto that branch and a fast-forward. Nothing is pushed.
- **The ledger.** An implementer whose issue outgrows one sitting hands off through the `ledger` skill, and the coordinator starts an **Issue Coordinator** on that issue. An issue whose body already holds a ledger resumes there.
- **One issue.** The ledger lives in an issue body, so the work must be an issue. A set of tickets is `/implement-spec`'s.

**The trigger.** A second **Prompt hook** beside the skill, `implement-hook.sh`, fires when the prompt starts with `/implement` and the name ends there, so `/implement-spec` stays with ADR 0008's hook. `/implement-coordinator` is the direct entry and gets the frontmatter's Sonnet.

## Considered options

- **Build in the session's own checkout, on the current branch.** No second target directory to compile. Rejected: the ledger needs a Branch and a Base, the reviews need a range to read, and other sessions share that checkout.
- **A merger subagent for the landing,** as implement-spec has. Rejected: one branch lands once on a base that rarely moved; a rebase that stops goes to the Think agent.
- **One file for what the two coordinators share** (the model table, the Deep model's fallback, the Think agent). Left for when a third coordinator appears: today each skill reads whole without the other, and the shared text is three sentences.

## Consequences

- `scripts/install.sh` places three prompt hooks.
- The Deep model's fallback is written in both coordinator skills; a change to it is a two-file edit. Superseded by ADR 0011: the shared text moved to one file.
- A Rust issue compiles in a fresh worktree, so its first build is cold apart from sccache.
