---
name: checkpoint
description: "Commit the working tree as a checkpoint; the push line is the operator's."
allowed-tools: Bash(git add *) Bash(git commit *) Bash(git status *) Bash(git diff *)
---

## Current state
- Status: !`git status --short`
- Diff: !`git diff HEAD 2>/dev/null || echo "(no commits yet: every file in status is new)"`

## Instructions
Commit the current working tree as a checkpoint:
1. Stage the relevant changes with `git add`.
2. Write a Conventional Commits message (feat:/fix:/refactor:/chore:) derived from the diff above: what changed, and above all why, so the history explains the decision and not only the edit. Keep it plain ASCII.
3. Commit. Where a pre-commit hook runs the checks (`git config core.hooksPath` names a hooks directory), the commit takes a minute or more: run it in the background with its output to a logfile in the scratchpad, keep working, and report when it lands; stage nothing and start no second commit while it runs, since git writes the tree after the hook returns. The push line is the operator's: never push.
4. Report the commit hash and a one-line summary; if the hook failed, the failing stage from the log.

If the working tree is clean, do nothing.

