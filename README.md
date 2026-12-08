# agent-config

Personal Claude Code configuration: the global working rules, skills that complement [mattpocock/skills](https://github.com/mattpocock/skills), and the templates those skills write into a repo.

## Install

```sh
git clone <this repo> ~/agent-config
~/agent-config/scripts/install.sh
```

The script symlinks every skill into `~/.claude/skills`, writes the two-line `~/.claude/CLAUDE.md` that imports [`global/AGENTS.md`](global/AGENTS.md) (it leaves a CLAUDE.md it did not write alone and prints the line to add), adds four prompt hooks to `~/.claude/settings.json` (they need `jq`): one brings `frontier-coordinator`'s changes to `/implement-spec` (ADR 0008), one brings `implement-coordinator`'s to `/implement` (ADR 0010), the third sends a `/triage` of several issues to `mega-grill` (ADR 0009), and the fourth repeats the global file's rule for a question beside every prompt that ends in a question mark. It also installs the marketplace plugins. A `git pull` then keeps everything current; re-run the script after adding or renaming a skill, or after moving the repo (the import line and the links carry its path).

## The global file

[`global/AGENTS.md`](global/AGENTS.md): the working rules that load in every session, one line each. Habits only; anything longer is a skill.

## Skills

**User-invoked**: [`setup-rust`](skills/setup-rust/SKILL.md), [`setup-container-releases`](skills/setup-container-releases/SKILL.md), [`release`](skills/release/SKILL.md), [`frontier-coordinator`](skills/frontier-coordinator/SKILL.md), [`implement-coordinator`](skills/implement-coordinator/SKILL.md), [`mega-grill`](skills/mega-grill/SKILL.md).

**Model-invoked**: [`rust-conventions`](skills/rust-conventions/SKILL.md), [`database-conventions`](skills/database-conventions/SKILL.md), [`sqlite-conventions`](skills/sqlite-conventions/SKILL.md), [`release-conventions`](skills/release-conventions/SKILL.md), [`issue-habits`](skills/issue-habits/SKILL.md), [`checkpoint`](skills/checkpoint/SKILL.md), [`grilling-form`](skills/grilling-form/SKILL.md), [`ledger`](skills/ledger/SKILL.md).

Each skill's description, in its SKILL.md, says what it is and when it fires.

## Config

`config/ports.md` (untracked and ignored, local to each machine): the port registry, every fixed localhost port an app binds, one row each; its rules are in [`config/port-rules.md`](config/port-rules.md), and the Ports rule in the global file points at both.

[`config/sccache.md`](config/sccache.md): sccache on the dev box, the git build, the rustc wrapper and the cache settings, with the steps that restore them after a container rebuild; the Harness rule in the global file points at it.

Vocabulary is in [CONTEXT.md](CONTEXT.md); decisions in [docs/adr/](docs/adr/).
