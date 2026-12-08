# Habits live in a global file, conventions in model-invoked skills, repo shapes in user-invoked scaffolds

ADR 0001 kept the Rust conventions out of the global instructions file because every session would pay their context whether or not it touched Rust. The rules that have accrued since as per-project memories are a different kind: habits about how the agent works with its operator (commits in the background, a question gets an answer and not an action, one item per message, the narrow reading of an instruction), a few dozen short lines that apply to every session in every language. Those go in one global file, `global/AGENTS.md`, one line per rule with its why. Anything that needs more than a line, or fires only on a kind of work, is a model-invoked skill (`issue-habits`, `database-conventions`, `sqlite-conventions`, `release-conventions`, `grilling-form`); anything that is placed in a repo once is a user-invoked scaffold (`/setup-rust`, `/setup-container-releases`, `/release`), with language-specific parts left as marked slots for the language skill to fill. Memory stays per project and starts empty: the repo carries no memory seeds, because a memory the agent did not earn in that project is read with the caution a recalled memory deserves, while an instruction is read as an instruction.

The global file reaches the harness through a two-line `~/.claude/CLAUDE.md` whose `@` line imports it, written by the install script when absent. Not a symlink: the harness documents a symlinked CLAUDE.md as skipped in one session kind, and the import form is the documented one. The skills stay symlinks, which the harness documents as supported.

## Considered options

- Everything in skills. A habit has no kind of work to fire on; it would never load, or always, which is the global file with an extra hop.
- Everything in the global file. ADR 0001's cost: the Rust and database rules are pages, paid in every session.
- Memory seeds copied into each project's memory directory. Rejected for the reason above; also one more mechanism to keep in step.
- Vendoring mattpocock/skills as a submodule served from a marketplace in this repo. The plugin's namespace is its own name, so it would have kept every `/mattpocock-skills:` reference true; declined because no skill of theirs has been patched and the official marketplace tracks upstream on its own. The day a patch is needed, the install script can switch to a local marketplace.

## Consequences

- The global file is capped by intent at about eighty lines; a rule that wants more becomes a skill.
- A new machine is `git clone` and `scripts/install.sh`.
- The habits' own record is this repo; the per-project memories that spawned them are retired as each lands.
- The presentation of a grilling round as a form artifact (`grilling-form`) came from the operator on 2026-09-07 and was refined by request: answers to their questions in the page, growing text boxes, content-sized code blocks, diagrams in rounds.
