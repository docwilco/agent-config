---
name: setup-rust
description: "Set up a Rust repo my way, tracked pre-commit hook, single-source checks script, CI, pedantic clippy with site-level expects, MSRV, snake_case naming. Idempotent; re-run to resume."
disable-model-invocation: true
---

# Rust repo setup

Scaffold a Rust repo so its hook, its CI, and its lint policy all come from one place, then triage the lints until the policy is real. The conventions and the triage procedure themselves live in the `rust-conventions` skill: invoke it before step 2 and follow it verbatim in step 6. This skill only decides what to place where.

Every step checks the current state before acting, so re-running after an interruption resumes where it stopped.

## 1. Explore

Read before asking:

- `Cargo.toml`: present? single package or workspace? edition, `rust-version`, package names with hyphens
- hooks: `.githooks/`, `.husky/`, `.pre-commit-config.yaml`, `lefthook.yml`, `core.hooksPath` in git config
- CI: `.github/workflows/*.yml`, `.github/actions/cargo-cached/action.yml`
- `git remote -v`, default branch (`git symbolic-ref refs/remotes/origin/HEAD`, else the current branch, else `main`)
- `README.md`, `AGENTS.md`, `CLAUDE.md`, `.gitignore`, `clippy.toml`, `scripts/checks.sh`
- toolchain: `cargo --version`, `cargo msrv --version`; the hook's tools: `rsync`, `cargo sweep --version`

**Done when:** you can list, per scaffold file, whether it exists already, and every deviation from the conventions (hyphenated crate, edition before 2024, foreign hook or CI setup) is named.

## 2. Fresh init (only when there is no Cargo.toml)

Ask whether the crate is a library or a binary. The package name is the directory name in snake_case; when the directory name has a hyphen, offer to rename the directory to match, and either way use the snake_case name:

```sh
cargo init --lib --name my_tool   # or --bin
```

`git init -b main` first if the directory is not a repo.

## 3. Resolve deviations

Two classes, handled differently:

- **Replace outright**: a foreign hook manager (Husky, pre-commit framework, lefthook) and an existing CI workflow that runs fmt, clippy, or test. Remove the foreign config and its dependency, keep unrelated workflows (release, pages).
- **Report and ask**: a hyphenated crate name (renaming a published crate breaks consumers) and an edition before 2024 (`cargo fix --edition` touches real code). State the cost of each, then ask. Apply only what the user picks.

## 4. Scaffold

Place each of these unless it already exists with the same purpose; when a file exists, update it in place rather than appending a duplicate:

| target | source |
| --- | --- |
| `.githooks/pre-commit` (executable) | [templates/pre-commit](templates/pre-commit); needs `rsync` (apt) and `cargo-sweep` (`cargo install cargo-sweep --locked`), install either that is missing. It skips the checks for a prose-only commit and runs only `cargo metadata --locked` for a Bump (`release-conventions`); a repo whose hook predates either skip gets the template's head. A repo whose hook exports `CARGO_TARGET_DIR` or `RUSTC_BOOTSTRAP` predates its sccache server and atime sweep and gets the template's tail; sharing every compile across worktrees takes an sccache after 0.19.0 (mozilla/sccache#2918) |
| `.githooks/sweep.sh` | [templates/sweep.sh](templates/sweep.sh); the target sweep both hooks source; needs `jq` (apt) and `cargo-sweep` |
| `.githooks/post-merge` (executable) | [templates/post-merge](templates/post-merge); sweeps the checkout's target after a merge, so a checkout that lands branches by fast-forward is swept too |
| `scripts/checks.sh` (executable) | [templates/checks.sh](templates/checks.sh) |
| `.github/workflows/ci.yml` | [templates/ci.yml](templates/ci.yml), `__DEFAULT_BRANCH__` replaced |
| `.github/actions/cargo-cached/action.yml` | [templates/cargo-cached-action.yml](templates/cargo-cached-action.yml); every cargo job in ci.yml runs through it, and `/setup-container-releases`' Release jobs use it too |
| `clippy.toml` | [templates/clippy.toml](templates/clippy.toml) |
| `README.md`, a `## Development` section | [templates/readme-development.md](templates/readme-development.md), written for a human who cloned the repo without this skill |
| `AGENTS.md` (or `CLAUDE.md` if that is the one that exists; `AGENTS.md` when neither does), a `## Development` section | [templates/agents-development.md](templates/agents-development.md) |

Then:

- `git config core.hooksPath .githooks`
- `.gitignore`: contains `/target`; `Cargo.lock` is committed, remove it from `.gitignore` if listed
- edition `2024` when the deviation step approved it or the repo is fresh
- `rust-version`: keep an existing value. Otherwise install `cargo-msrv` if missing (`cargo install cargo-msrv --locked`), run `cargo msrv find`, and write the result with a comment: `# floor found with cargo msrv find, <date>`. In a workspace it goes in `[workspace.package]` with `rust-version.workspace = true` in members.
**Done when:** every row of the table is in place, `git config core.hooksPath` prints `.githooks`, and both Development sections exist.

## 5. Green, then commit

Run `scripts/checks.sh all`. At this point the manifest holds only the lints the repo already had, so what fails here is formatting, plain clippy warnings, tests, or docs. Fix formatting and clippy findings through the triage procedure in `rust-conventions`. A failing test is reported to the user, not fixed silently.

When the script passes, invoke the `checkpoint` skill. The commit goes through the new hook, which is the smoke test.

**Done when:** the scaffold is committed and the hook ran during that commit.

## 6. Lint triage

Follow `rust-conventions`' [`lint-triage.md`](../rust-conventions/lint-triage.md) for the policy lints, with its command-line `LINTS` flags for every lint not yet in Cargo.toml. Even a fresh `cargo init` trips pedantic (its template `add` function wants `#[must_use]`), so run the procedure on every repo; a fresh one is done after the auto-fix commit and one enabling commit. On an existing repo the procedure produces one auto-fix commit, one commit per resolved lint, and one enabling commit per lint.

**Done when:** `scripts/checks.sh clippy` passes with no command-line lint flags and every policy lint is in Cargo.toml.

## 7. Report

Summarise what was placed, what was replaced, which deviations the user declined, and the commits made. Mention the one-time `core.hooksPath` step for other clones.
