# Agent Config

A personal Claude Code configuration repo: skills that complement Matt Pocock's skills, and the global working rules and repo templates that go with them. The first set makes a Rust repo look the way its owner likes and keeps it that way.

## Language

**Skill**:
A `SKILL.md` folder under `skills/`, symlinked into `~/.claude/skills`. User-invoked (typed as `/name`) or model-invoked (the agent reaches it from its description).

**Global file**:
`global/AGENTS.md`, the working rules that load in every session through the **Import line**. Habits only, one line each with its why; a rule that needs more is a **Skill**.
_Avoid_: global CLAUDE.md (the harness's name for where it reads, not the file)

**Import line**:
The two-line `~/.claude/CLAUDE.md` the **Install script** writes, whose `@` line makes the harness read the **Global file**. Not a symlink.

**Install script**:
`scripts/install.sh`: links every **Skill** into `~/.claude/skills`, writes the **Import line** when absent, installs the marketplace plugins; clobbers nothing it did not write.

**Habit**:
A rule about how the agent works with its operator, independent of language and repo; lives in the **Global file**.
_Avoid_: preference

**Language slot**:
A marked place in a scaffold template that a language skill fills: how the Version is read, the build step, what the image copies.

**Release shape**:
What builds and ships a project's **Release**: the container shape `/setup-container-releases` places in a server project (the image job on main that builds and pushes, the release job of the same run that makes the tag and names the image when the Version is untagged, the deploy script, the unit, the **Deploy section**), or the GitHub Release shape, a workflow that attaches the built **Release asset** to a GitHub Release, where the operator makes the tag with the tag script.

**Release**:
A Version cut to ship: the **Bump**, the push, and the tag: made by main's run once green in the container shape (which names the image that run pushed, pulled by the server by name), or by the operator before the push in the GitHub Release shape (whose tag's run builds the **Release asset**).
_Avoid_: deploy (pulling a Release is the deploy), version bump (one step of it)

**Workflow artifact**:
What a CI job uploads and another downloads, inside one run: the hand-over of bytes across a job boundary, kept a few days. A cache is a hint and never a hand-over.
_Avoid_: artifact (three things carry the word), run artifact (reads as Cloud Run)

**Release asset**:
The file a GitHub Release carries, built by the tag's run in the GitHub Release shape and installed by hand.
_Avoid_: artifact, attachment

**Version**:
The `X.Y.Z` the manifest carries, read as Cargo reads it below 1.0: the leftmost non-zero number is the major. The Release tag is `v` plus the Version.

**Release candidate**:
A **Release** named `X.Y.Z-rc.N`, tried before the Release it is named for: pulled on the server by name, or installed from a GitHub pre-release.
_Avoid_: beta

**Bump**:
The commit that changes the **Version** and nothing else. In the GitHub Release shape it is the last before the push, so the Release tag sits on the head of the push; in the container shape its place in the push does not matter.
_Avoid_: version commit

**Deploy section**:
The `## Deploy` section the container **Release shape** places in a project's AGENTS.md: the registry, the mounts and flags, what counts as breaking, the config keys each **Release** retired.

**Scaffold**:
The files `/setup-rust` places once in a target repo: hook, checks script, CI workflow, `clippy.toml`, lint tables, README and CLAUDE.md sections.
_Avoid_: setup, boilerplate

**Checks**:
The stages in `scripts/checks.sh`: fmt, clippy, test, docs, and any stage a **Convention** adds (sqlx). The single source of truth that both the **Hook** and CI run.
_Avoid_: lints (a lint is one rule inside the clippy stage), tests (one stage of the checks)

**Hook**:
The tracked `.githooks/pre-commit` script, enabled with `git config core.hooksPath .githooks`, that runs the **Checks** before every commit.

**Convention**:
A rule the agent applies while writing Rust that no lint can enforce (naming, error-type pattern, when a workspace is warranted). Conventions live in the `rust-conventions` skill.
_Avoid_: lesson, guideline

**Policy lint**:
A lint the conventions require enabled in every repo: clippy `pedantic`, `undocumented_unsafe_blocks`, and rustc `unsafe_op_in_unsafe_fn`.

**Lint triage**:
The procedure that turns a policy lint's findings into fixes or **Site-level expects**, one lint at a time, one commit per lint, ending with the lint entering Cargo.toml.
_Avoid_: lint campaign, cleanup

**Site-level expect**:
An `#[expect(lint, reason = "...")]` on the smallest item containing a finding, where the reason names the invariant that makes the finding safe.
_Avoid_: allow, suppression

**Blanket allow**:
A crate- or module-wide `#![allow(...)]`, or a lint set to `allow` in Cargo.toml. Never used; the conventions forbid it.

**Ledger**:
An issue's plan, tasks and notes, kept in its body between `<!-- ledger:start -->` and `<!-- ledger:end -->` so work survives across fresh runs. Owned by the `ledger` skill; changed only through its write script.

**Ledger run**:
A fresh agent that reads the **Ledger**, does one task, writes the Ledger back and hands back one line.

**Issue Coordinator**:
`issue-coordinator.sh`: drives headless **Ledger runs** on one issue until it is complete or blocked.
_Avoid_: ledger loop

**Frontier Coordinator**:
The agent running implement-spec with `frontier-coordinator`'s changes. The frontier is every ticket whose blockers are all done.

**Implement Coordinator**:
The agent running implement on one issue with `implement-coordinator`'s changes: it starts the implementer and the reviews, and builds nothing itself.

**Issue branch**:
The **Implement Coordinator**'s branch for one issue, `issue-<N>-<short-name>` in a worktree, cut from the branch the session started on and landed on it by rebase and fast-forward.

**Integration branch**:
implement-spec's single branch that every ticket branch lands on. Local only; the operator pushes.
_Avoid_: PR branch

**Deep model**:
The model for the **Think agent** and the final review, under either coordinator: Fable, or Opus with `no-fable` or once Fable is refused.

**Think agent**:
A read-only agent on the **Deep model** that the **Frontier Coordinator** or the **Implement Coordinator** starts on a complication. It returns a diagnosis with one next step.

**Prompt hook**:
The `UserPromptSubmit` entry the **Install script** puts in `~/.claude/settings.json`. On `/implement-spec` it points the agent at `frontier-coordinator`'s changes; on `/implement`, at `implement-coordinator`'s; on `/triage` naming several issues or a bucket, at `mega-grill`; on a prompt that ends in a question mark, it repeats the global file's rule that a question gets an answer and work waits for a **Go-ahead**.

**Go-ahead**:
An imperative from the operator that starts work ("build it", "continue", `/implement`). A question, pending work, a standing instruction and a resumed session are not one.
_Avoid_: hook (that is the pre-commit **Hook**)

**Board**:
A repo's standing grilling page for mega-grill: one artifact that renders from its db, one **Section** per issue, a status strip on top. Its link lives in the repo's `docs/agents/mega-grill.md`.
_Avoid_: mega-grill page, dashboard

**Section**:
One issue's part of a grilling page: its plain-words paragraph, its rounds, its own Send, and in the end its final check. A single grilling is a page with one Section.

**Simple issue**:
An issue whose triage outcome is plain without questions (a duplicate, already built, a clear reproducible bug, already rejected). The main session handles its **Section** itself.

**Full issue**:
An issue that needs design decisions. It gets an **Issue agent**.

**Issue agent**:
The agent that grills one **Full issue** across rounds, continued with SendMessage. It writes no repo docs; the main session writes its rounds to the db and records it at confirm. At most 8 work at once.

**Parked**:
An **Issue agent** switched out to make room for a waiting issue: idle with its context, not counted toward the 8, continued when switched back.
_Avoid_: paused, stopped

**Build slot**:
One of 3 permissions to build that the main session hands to **Issue agents**. The holder builds in its own worktree with `CARGO_BUILD_JOBS=3`.

## Relationships

- The **Hook** and CI both run the **Checks**
- A **Scaffold** installs the **Hook**, the **Checks**, and the **Policy lints**
- **Lint triage** resolves each **Policy lint** into fixes or **Site-level expects**
- **Conventions** cover what **Policy lints** cannot
- A **Release** is the **Bump**, its tag and the push; the **Release shape** is what builds and ships it; the container shape's **Deploy section** says what a Release may break
- The **Global file** holds **Habits**; a **Skill** holds a **Convention** or the container **Release shape**; the **Install script** puts both on a machine
- The **Prompt hook** brings the **Frontier Coordinator**'s changes to `/implement-spec`; a ticket too big for one context goes to an **Issue Coordinator**, whose **Ledger runs** share the **Ledger**
- The **Prompt hook** brings the **Implement Coordinator**'s changes to `/implement`: an implementer builds one issue on its **Issue branch**, and an issue too big for one context goes to an **Issue Coordinator**
- `/triage` on several issues reaches mega-grill through the **Prompt hook**; the **Board** holds a **Section** per issue; each **Full issue** has an **Issue agent**, which may hold a **Build slot** or be **Parked**
