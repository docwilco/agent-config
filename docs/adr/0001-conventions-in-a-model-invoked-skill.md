# Rust conventions live in a model-invoked skill, not in each repo's CLAUDE.md

`/setup-rust` scaffolds a repo once, but the conventions it stands for (naming, site-level expects, SAFETY comments, the lint triage procedure) need to shape every later Rust edit. We keep them in one model-invoked skill, `rust-conventions`, that fires whenever Rust is written, and `/setup-rust` writes only a repo-specific Development section plus a one-line pointer into the target repo's CLAUDE.md.

## Considered options

- Copy the conventions into every scaffolded repo's CLAUDE.md. Guaranteed to load, but each copy goes stale the moment a convention changes, and repos that never ran `/setup-rust` get nothing.
- Put them in the global `~/.claude/CLAUDE.md`. Always loaded, in every session, Rust or not: context load paid for nothing most of the time.

## Consequences

- One edit here changes behaviour in every repo, including ones scaffolded before the change.
- Loading depends on the skill description triggering. The description carries the trigger branches explicitly; if it misfires in practice, the fallback is a pointer line in the target CLAUDE.md, which `/setup-rust` already writes.
