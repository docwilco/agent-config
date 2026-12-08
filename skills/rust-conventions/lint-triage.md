# Lint triage

The procedure of the `rust-conventions` skill that turns a policy lint's findings into fixes or site-level expects, one lint at a time, one commit per lint, ending with the lint entering Cargo.toml.

Run this whenever clippy reports findings, and when a policy lint is being switched on in a repo that predates it. A lint enters Cargo.toml in the same commit that makes it clean; until then it runs from the command line:

```sh
LINTS="-W clippy::pedantic -W clippy::undocumented_unsafe_blocks -W unsafe_op_in_unsafe_fn"
cargo clippy --workspace --all-targets -- -D warnings $LINTS
```

Drop from `LINTS` any lint already in Cargo.toml.

### 1. Auto-fix

On a clean tree, apply every machine-applicable suggestion and commit the lot as one commit:

```sh
cargo clippy --workspace --all-targets --fix -- $LINTS
```

Run `scripts/checks.sh test` before committing: a suggestion that compiles can still change behaviour. Commit message: `refactor: apply clippy auto-fixes`.

**Done when:** the auto-fix commit exists, or `--fix` changed nothing.

### 2. Collect

Run clippy again with `--message-format short`, group the findings by lint name, count sites per lint.

### 3. Classify each lint

**Silent fix** when the change is local and preserves behaviour (`needless_pass_by_value`, `redundant_closure_for_method_calls`, `semicolon_if_nothing_returned`, `uninlined_format_args`, `must_use_candidate`, `items_after_statements`, and their kin). Apply the fixes and commit, one commit per lint: `refactor: resolve clippy::<lint>`.

**Grill** when any of these holds:

- the fix could change behaviour: every `cast_*` lint, `float_cmp`, `wildcard_enum_match_arm`
- the fix is a refactor that needs a plan: `too_many_lines`, `too_many_arguments`, `cognitive_complexity`
- the right answer is an expect whose reason only the user can supply
- the fix needs domain text: `missing_errors_doc`, `missing_panics_doc`, `doc_markdown` on a term that might belong in `clippy.toml`

### 4. Grill, one question per lint

Ask about every grilled lint in one round, then wait for the answers. Each question links the lint's documentation and every site as a clickable file link, so the code can be examined without searching:

```
❓ **clippy::cast_possible_truncation** (7 sites)
https://rust-lang.github.io/rust-clippy/master/index.html#cast_possible_truncation
<one sentence: what the lint catches and the usual fix>

- [src/codec.rs:41](src/codec.rs#L41): `len as u16`
- [src/codec.rs:88](src/codec.rs#L88): `offset as u32`
- ...

Options: **fix all** / **expect all** with one reason / **split** per site

➡️ <recommendation and why, e.g. "fix all: every site has a TryFrom">
```

rustc lints (`unsafe_op_in_unsafe_fn`) link to `https://doc.rust-lang.org/rustc/lints/listing/warn-by-default.html#<lint-name>`.

Apply each answer and commit per lint: `refactor: resolve clippy::<lint>` when fixed, `chore: expect clippy::<lint> at <n> sites` when reasons were added.

### 5. Enable

When a lint is clean, add it to Cargo.toml (`pedantic` is one entry that covers all of its members) and commit: `chore: enable clippy::pedantic`. Run `scripts/checks.sh all` first; the hook will run it anyway.

**Done when:** every policy lint is in Cargo.toml and `scripts/checks.sh clippy` passes with no command-line lint flags.
