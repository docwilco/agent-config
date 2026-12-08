---
name: rust-conventions
description: "Rust conventions. Use before writing or editing any Rust code or Cargo.toml, and whenever clippy reports findings to resolve or a lint is being switched on."
---

# Rust conventions

## Naming

A package's name, its crate name, its directory, and its binary name are one identical snake_case string: `my_tool`, `my_tool_lib`. Hyphens appear only in Cargo feature names (`tiny-static`).

Why: Cargo already rewrites `my-tool` to `my_tool` for the library target, `use` paths, `--cfg` values and `CARGO_PKG_NAME`-derived identifiers, and tools that infer paths from the package name (cargo-readme, script globs) trip on the difference. One spelling means the name is never translated between contexts.

The one exception is a package that stands in for a registry crate under `[patch.crates-io]`: a patch replaces by name, so the package keeps the registry's spelling, hyphens included. It lives under `patches/<registry-name>/`, not beside the members, so the odd spelling is seen next to its reason, and its manifest header says which crate it stands in for and when it retires.

## Types

A value the program itself defines (a stage, a kind, a mode, a command) is an enum the moment it is in hand: map keys, struct fields, function parameters, never its name as a string. A string can name a variant that does not exist, and a misspelled literal vanishes from a map instead of failing to compile. Give the enum `serde` impls that write and read its wire name so JSON and config stay readable, and derive `Ord` and `Hash` so it keys a map as a string would. A string-typed site that a review finds is fixed in the same pass; the sites the pass leaves are raised as their own issue, never left unmentioned.

## Lint policy

The **policy lints** run in every crate, as warnings in the manifest and promoted to errors by `-D warnings` on the clippy command line in `scripts/checks.sh` and CI:

```toml
# single package: [lints.*]; workspace: [workspace.lints.*] here and
# [lints] workspace = true in every member
[lints.rust]
# an unsafe fn body gets no implicit unsafe powers: every unsafe operation
# carries its own block and its own SAFETY comment
unsafe_op_in_unsafe_fn = "warn"

[lints.clippy]
# Pedantic with no blanket allows: every finding is fixed or carries a
# site-level #[expect(..., reason = "...")] naming the invariant that makes
# it safe.
pedantic = { level = "warn", priority = -1 }
# every unsafe block carries a // SAFETY: comment
undocumented_unsafe_blocks = "warn"
```

Every finding is **fixed** or carries a **site-level expect** on the smallest item that contains it:

```rust
#[expect(clippy::cast_possible_truncation, reason = "len <= MAX_ENTRIES, which fits u16")]
```

The reason names the invariant that makes the finding safe. `expect` rather than `allow`: the compiler flags the attribute when the finding disappears, so it cannot outlive its reason. Allowances live at the site: a crate-wide `#![allow]`, a module-wide one, or a lint set to `allow` in Cargo.toml is a blanket allow and is never written.

A restriction lint that earns its keep in one crate (`indexing_slicing` and `string_slice` in a parser of untrusted input, where an index the input puts out of bounds must fail as a parse error and never as a panic) goes on as a crate-root `#![warn(...)]` with a comment naming why that crate and no other, never in the manifest, never as an allow; it enters in the commit that makes the crate clean, like any other lint.

`clippy.toml` has one job: `doc-valid-idents` for proper names that `doc_markdown` would wrap in backticks and that are not linkable anywhere in the repo. Every other lint is answered in code.

Lints that deserve a second look:

- `too_many_lines` is a smell: the function wants splitting. An expect needs a reason the function is irreducible (one `match` over a large enum, a generated table).
- `cast_*` lints get scrutiny: reach for `From`, `TryFrom`, `try_into`, or the `cast_signed`/`cast_unsigned` family first. An expect states the bound that makes the cast lossless.

CI installs the current stable the day it ships, so a red CI clippy job with a green local hook is a new lint, not a code change. Fix it from the run's log (`gh run view <id> --log-failed`), tell the user the version gap (`rustup check`), and leave the toolchain to them: never install or switch one yourself.

## Unsafe

Every `unsafe` block carries a `// SAFETY:` comment naming the invariant it discharges. Inside an `unsafe fn`, each unsafe operation gets its own block and comment (that is what `unsafe_op_in_unsafe_fn` enforces).

## Errors

Error types are enums deriving `Display`, `Error`, and `From` via `derive_more`:

```toml
derive_more = { version = "2", features = ["display", "error", "from"] }
```

One error enum per crate, not per module: a crate with five modules has one `Error`, not six. `src/error.rs` holds `Error`, `Result<T, E = Error>`, and `Exit`. An executable that is a thin wrapper over its own library (`my_tool` over `my_tool_lib`, the usual split, made so the code is testable as a library) reuses the library's `Error` and `error` module rather than declaring its own, which is why `Exit` lives there. Only an executable with real logic of its own gets a second `Error`, with a bare `From` variant for the library's.

```rust
#[derive(Debug, Display, Error, From)]
pub enum Error {
    #[display("{what}: {source}")]
    #[from(ignore)]
    While { what: String, source: Box<Error> },
    #[display("{_0}")]
    Io(std::io::Error),
    #[display("reading {}: {source}", path.display())]
    #[from(ignore)]
    Read { path: PathBuf, source: std::io::Error },
    #[display("{_0}")]
    #[from(ignore)]
    Malformed(#[error(not(source))] String),
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
#[repr(u8)]
pub enum Exit {
    Io = 3,
    Malformed = 5,
}
```

Variants are failure kinds with context fields, never one per call site. `From` is derived on one bare variant per source type (`Io(std::io::Error)`, `Db(rusqlite::Error)`) so `?` is the default. A contextual sibling (`Read { path, source }`) opts out with `#[from(ignore)]` and is built with `map_err` where the site has the context. `While { what, source: Box<Error> }` is the general form of that: any error plus a note on what was being attempted, displayed `what: source`. Build it with the `WhileDoing` trait, `.while_doing(|| format!(..))?`, implemented on every `Result<T, E: Into<Error>>`. Parsers use `Malformed(String)`: the message is the value, nothing matches on which expectation failed. Its helpers are `malformed!(cond, "..")`, `bail_malformed!("..")`, and the `OrMalformed` trait (`.or_malformed(|| ..)?` on an `Option` or any `Result` with a `Display` error). Test doubles behind trait seams fail with one `Failed { reason }` variant, never a per-trait error type.

In a binary, every non-zero exit is an `Exit`. `Exit` is a fieldless `#[repr(u8)]` enum with explicit discriminants starting at 3, so a duplicate code is a compile error (E0081). `Exit::ALL` lists every kind in code order. `Exit::reserved(code)` names 0, 1, 2, 101, and 126 and up as never assigned. `Error::exit_code(&self) -> Exit` is one `match` with no wildcard arm: a new variant does not compile until it has a kind. Contextual siblings share their bare variant's arm (`Io(_) | Read { .. } | CreateDir { .. } => Exit::Io`); `While` returns its source's kind. `Exit::table()` renders the markdown table, and a test asserts it equals the block in the deploy doc and that no `ALL` entry is reserved. `main` prints `error: {e}` once and exits `e.exit_code().code()`.

## Tests

Temporary files and directories in tests and benches go under cargo's scratch directory, `CARGO_TARGET_TMPDIR`, never the system temp directory. In a single package that is `tempfile::tempdir_in(env!("CARGO_TARGET_TMPDIR"))`. A workspace wraps it in one `scratch_dir!()` macro in a dev-only library, `my_tool_test_support`, which also re-exports `TempDir`, so test packages depend on it and not on `tempfile`. It is a macro and not a function because cargo sets the variable only while it compiles an integration test or bench: `env!` has to expand inside the test itself.

Build scripts write under `OUT_DIR`, and so does any script a build script runs, which inherits it. A script that drives the build (a checks runner, a query-cache refresh: anything that calls cargo) keeps its scratch under the target directory, and asks cargo where that is: `cargo metadata --format-version 1 --no-deps | jq -r .target_directory`. Cargo exports no variable for it. `CARGO_TARGET_DIR` is one cargo reads, and a config file can set the directory as well, so only cargo knows the answer. `--no-deps` keeps the call offline and to a few hundredths of a second; `--format-version 1` pins the JSON shape the script parses (1 is the only version there is, and cargo warns on every call that leaves the flag out).

Why: the scratch directory is on the build output's filesystem, so a test can hard-link a built binary into place instead of copying it (a copy that another test thread forks across is how `ETXTBSY` happens); `cargo clean` sweeps whatever a killed run leaves behind; and the system temp directory is shared with every other program on the machine. A unit test gets no scratch variable, so a unit test that needs the filesystem is an integration test. Code that needs scratch space at run time uses the system temp directory: the rule is about tests and builds.

A test over a set of inputs is one `#[test_case(...)]` per input with the `test-case` crate (`test-case = "3"`, a dev-dependency, no features), never a loop inside one `#[test]`: each case runs on its own thread, fails by its own name, and the list reads as a table. An expensive fixture the cases share (a large decoded fixture, a built store) is made once behind a `OnceLock`. The crate is already chosen, so it needs no dependency question.

When tests do heavy computation, the dev profile carries dependencies at opt-level 3 and the workspace's own code at opt-level 1 (`[profile.dev.package."*"] opt-level = 3` and `[profile.dev] opt-level = 1`), under a comment naming the measurement: an unoptimised decoder or inner loop makes a test stage of minutes out of one of seconds, and `test` inherits `dev`, so the stage's build and its tests share one set of artifacts. The lines go in the root manifest and nowhere else: the cargo-cached action refuses a tracked `.cargo/config.toml` (ADR 0003), and CI's cache key moves with the tree (ADR 0004), so the change is one warm rebuild of the dependencies and a save. The price is one cold rebuild of every dependency per target directory (the working tree's, the hook's snapshot, each worktree, CI's cache once); a rebuild after an edit is within the plain profile's spread. The release profile, debug assertions, overflow checks and the lints stay as they are.

Every workspace's dev profile keeps only line tables for its dependencies (`debug = "line-tables-only"` under `[profile.dev.package."*"]`, in the root manifest beside any opt-level line), under a comment naming the measurement: a backtrace still names the file and line inside a dependency, and every binary sheds the rest of their debug info, which the linker copies into each one (on one workspace, the integration test binary went from 732 MB to 403 MB and the server from 515 MB to 256 MB, in every target directory, with the rebuild after an edit unchanged). The workspace's own crates keep full debug info. The price is the same one cold rebuild of every dependency per target directory.

One test file runs as `cargo build --workspace --all-targets && cargo test --workspace --test X`, and a binary as bare `cargo run` or `--bin X`; never select the package with `-p`. Resolver 3 unifies features over the packages and targets named on the command line, so `-p` resolves shared crates differently from `--workspace`, every crate with a different feature set gets a new metadata hash, and each `-p` run leaves a duplicate artifact set under `target/debug/deps` that cargo never removes. A command that names a test target (`cargo test`, `--all-targets`) adds the dev-dependencies to the resolution as well, so a plain `cargo build --workspace` resolves shared crates differently from `cargo test --workspace` (on one workspace, 51 crates with another feature set, each compiled twice, the second time at the dependency profile's opt-level: a cold CI test stage of 32 minutes where 17 would do); `--all-targets` on the build puts the build, the tests and clippy under one resolution with one set of artifacts. The build first: cargo builds a package's binaries for its own integration tests only, so a test that spawns another package's binary otherwise runs whatever the last build left, and a binary refusing a new flag or config key is this before it is a bug.

## Dependencies

Which crate to add is the user's decision, never the agent's: adding a dependency means the user has answered a question about it. Ask during grilling when the need is already visible in the design; otherwise ask at the moment the need appears during implementation, before writing either the `Cargo.toml` line or the hand-rolled substitute. The question names the candidates, and for each: what it does, maintenance signal (last release, downloads, who owns it), feature flags needed, and what the hand-rolled alternative would cost. Give a recommendation, then wait.

When the user has picked a crate, add it with exactly the features the code needs and nothing else. Read the crate's feature list first (`cargo info <crate>` lists them; docs.rs has a Feature flags tab) and map each needed capability to its feature. When the defaults pull in more than that, write `default-features = false` and list the needed features explicitly. Then confirm the build still passes: a feature the code silently relied on shows up as a compile error, which is the point of doing it now rather than at publish time.

The tree carries one rustls crypto provider, ring, which reqwest, sqlx and most rustls users already build. A crate whose default feature brings a second one, aws-lc-rs (google-cloud-storage and google-cloud-auth among them; `cargo tree -i aws-lc-rs -e features` names the path), goes in with `default-features = false`: aws-lc-sys is a cmake build of C, about 100 s in every cold target directory, which sccache does not cache. A crate built without its provider reads the process's, so every constructor of one of its clients first installs ring (`let _ = rustls::crypto::ring::default_provider().install_default();`, from one function), with `rustls` a direct dependency for that call.

## Packages

A package is a library or an executable, never both: cargo resolves dependencies per package, so a library that shares a package with a binary hands the binary's dependencies to everyone who links the library. An executable over a library is two packages: `my_tool` is the executable, the name people run and other programs spawn, and `my_tool_lib` is the library it is a thin wrapper over. The executable's name is the stable one, so the suffix goes on the library. The library's dependents then never inherit argument parsing, terminal, logging or client crates, and the library publishes without shipping a binary.

An executable people run is a `[[bin]]` in its own package. That includes dev tools: a fixture regenerator or a data build step is a `my_tool_dev` package, not a file under `examples/`. `examples/` holds short programs whose only purpose is to show the library's API; they are documentation, and `cargo run --example` is the only way anyone should reach them.

One package until a second one is genuinely needed: the executable for a library, a proc-macro crate, types shared by two binaries, or what a workspace's tests share (`my_tool_test_support`, a dev-only library; see Tests). Then a flat workspace: members at the repo root as siblings, lints in `[workspace.lints]` with `[lints] workspace = true` in each member.

Edition 2024. `Cargo.lock` is committed for libraries and binaries alike. `rust-version` is always set, with a comment naming what pins it.

## Versions

A version bump is its own commit, never inside a feature's. After editing the version in the manifest run `cargo update --workspace` and confirm `git status --short` lists `M Cargo.lock` before committing: the lock records the workspace's own packages with their versions, and a `--locked` build refuses a lock that still names the old one. `cargo metadata --no-deps` does not resolve and leaves the lock alone. The other direction bites too: any build or test after the manifest edit rewrites the lock in the working tree, so an unrelated commit made meanwhile is staged by path, not with `-u`.

## Lint triage

Whenever clippy reports findings, and when a policy lint is being switched on in a repo that predates it, run the procedure in [`lint-triage.md`](lint-triage.md): auto-fix, collect, classify, grill one question per lint, enable. It ends with every policy lint in Cargo.toml and `scripts/checks.sh clippy` passing with no command-line lint flags.
