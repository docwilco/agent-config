## Development

One-time, after cloning: `git config core.hooksPath .githooks`. The hook runs
`scripts/checks.sh` (fmt, clippy, test, docs) before every commit against a
snapshot of the index, so unstaged edits never reach the checks and the
working tree stays usable while they run; it needs `rsync`, `jq` and
`cargo-sweep`. CI runs the same script. Run a single stage with
`scripts/checks.sh clippy`. The same setting enables a post-merge hook: after
a merge or pull, fast-forwards included, it removes what the checkout's target
has not used in three days (`.githooks/sweep.sh`, which the pre-commit hook
runs too), and prints a line when it skips.

Clippy is pedantic with no blanket allows: every finding is fixed or carries a
site-level `#[expect(..., reason = "...")]` naming the invariant that makes it safe.
