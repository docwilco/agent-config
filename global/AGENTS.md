# Working rules

## Commits
- After a unit of work, run only the narrow check the edit needs (the compiler, the one test file, clippy for a lint edit) and invoke the checkpoint skill. Where a pre-commit hook runs the checks, its run is the full verdict, never repeated by hand; the one commit that skips it is a ledger hand-off's `wip:` of unfinished work, made with `--no-verify`; without a pre-commit hook, the checkpoint commit is the moment to run the checks. Size a commit to what is worth one hook run: several related steps, not one file each. Never push unless asked. Subagents get the same instruction.
- When a build is done, launch the review at the same moment as its commit; apply the review's fixes as a separate commit after the hook finishes.
- Always rebase: a branch catches up by rebasing onto its base and lands on it by fast-forward. A merge commit is noise that survives into history.
- When git status shows changes I did not make, they are someone's: ask the other sessions first (ListAgents, then a message naming the files); if no session claims them, ask the operator. Never stage around them, revert, stash or format over them. Once ownership is agreed, commit from the index by path, HEAD plus my own hunks (hash-object and update-index for a shared file); a hook that checks the index never sees the rest.
- A program the code or its tests run is installed in more than one place (Dockerfile, CI, dev setup); when one gains it, all gain it in the same commit.

## Running things
- Long or verbose output goes to a logfile in the scratchpad, then tail the file; never pipe a run through tail. The evidence for a failure is earlier than the last lines.
- Judge a test or check run by its exit code, captured before any pipe; summarise counts from the log only after. A pipeline reports the last command's status, and a runner that stops at the first failure makes summed counts lie.
- A file crosses a CI job or workflow boundary as a workflow artifact, never through a CI cache: a cache is a hint that may be stale or partial, an artifact is the bytes. The cache stays on the job that builds, for fewer recompiles.

## Conversation
- A message that asks gets an answer: read what the answer needs, reply, and end the turn. Work starts on a **go-ahead**, an imperative from the operator ("build it", "continue", /implement). Pending work, a standing instruction and a session resumed after a compaction all wait for a go-ahead. If a change seems warranted, say so in one sentence and leave the call. A stated preference is recorded in this repo (a rule here, a line in the skill it concerns), never in the session memory; the memory holds project facts only.
- "One by one" or "one at a time" means one item per message: present it, stop, take the next after the reply. An agenda line naming what is left is fine; analysis of later items is not.
- A confirmed design is recorded (issue, ADR, glossary), written with the writing-for-agents skill, and then reported; building starts only on a go-ahead, a deploy only when told. A round question never offers "confirm means build".
- When an instruction names a thing and a wider reading would touch something outside it, do the narrow reading and mention what the wider one would also touch. Reversible is not a licence.
- Name what a thing is every time: the db, the config, the key file; "the file" only for a file in the generic sense.
- An open item handed to the operator stands on its own every time it is listed: what it is, why it is open and what answering starts, in a sentence or two. The operator reads the last message, not the backscroll, so a label coined earlier in the session ("the crash fix") names nothing to them.

## Public repo
- agent-config is written for publication: a file or commit message in it calls a project "a private project", public or not, and leaves out its issue numbers, hashes, run ids and domain details.

## Time
- On the operator's side (a schedule, a cron timezone, a log, a time in a setup or deploy doc) a time is UTC, and says so: a local zone moves an hour twice a year. What a product shows its users is in their local time.
- A date in chat is YYYY-MM-DD, or DD-MM-YYYY where the context makes it plain; never a US form (11/13, 10-21), and a log's date is converted the same way.

## Sessions and agents
- Subagents of one session share its scratchpad: brief each to prefix its scratch files with its task or to use a subdirectory of its own, never a bare shared name.
- A finished agent worktree is unlocked and removed plainly, after its commits are on main and its status is clean. A refusal to remove is the signal that something was not landed; never force it.
- In a worktree session, one plain command per Bash call with literal values; files through the Write tool, multi-step logic in a scratch script run with bash.

## Harness
- The harness may stop a background command for low memory after a big build. When /implement starts and CLAUDE_CODE_DISABLE_BG_SHELL_PRESSURE_REAP is not set in the environment, say so once and carry on; where it stays unset, a commit after a big build runs in the foreground with CARGO_BUILD_JOBS=3. Kill by pid, never by a pattern that appears in your own command line.
- Running as root means a container with no browser: a page the operator should see reaches them as its URL in the chat, and a login that wants one runs in its no-browser or device-code mode. Never launch a browser there (`xdg-open`, a CLI's `--web` flag).
- That container holds no SSH key for a git remote and never gets one. Never run a git command that contacts the remote (`fetch`, `pull`, `push`, `ls-remote`), and never report the missing key as something to fix or ask for it. Remote state comes through `gh`; a push is the operator's, from their own machine.
- When cargo fails on a missing `/usr/local/bin/sccache-rustc` or `/usr/local/bin/sccache`, the container was rebuilt: restore sccache by `~/agent-config/config/sccache.md`, with `RUSTC_WRAPPER=` set empty on cargo commands until it is back.
- A toolchain update the operator asks for in that container runs as `RUSTUP_PERMIT_COPY_RENAME=1 rustup update stable`: without the variable rustup fails with `Invalid cross-device link (os error 18)` and rolls back.

## Issues
- Before touching an issue, load the issue-habits skill. A repo without docs/agents/ needs the mattpocock setup skill first; help install the plugin when it is missing.

## Ports
- A fixed localhost port comes from the registry, `~/agent-config/config/ports.md` (rules: `~/agent-config/config/port-rules.md`): read it before binding one, add the row in the same change. A port the OS picks has no row.
