## Development

`scripts/checks.sh` is the single source for checks; the pre-commit hook in
`.githooks/` and CI both run it. The hook checks a snapshot of the index, not
the working tree; a prose-only commit runs no checks, a Bump only the lock's. Rust conventions and lint triage come from the
`rust-conventions` skill: invoke it before editing Rust here.
