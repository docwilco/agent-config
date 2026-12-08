---
name: ledger
description: An issue's plan, tasks and notes kept in its body, so work on it survives across fresh runs. Use when an issue outgrows one context or stalls mid-implementation, when dispatched to an issue "with the ledger", or when an issue body holds a ledger.
---

# Ledger

A **ledger** is an issue's shared memory: a plan, a task list and notes, kept in the issue body between markers. A ledger run is a fresh agent that reads the ledger, does exactly one task, writes the ledger back, and hands back one line. The ledger carries everything the next run needs. Your conversation ends with your run; whatever is missing from the ledger is lost.

You arrive here one of two ways:

- **Mid-implementation**, working an issue in one sitting, when it outgrows that sitting → [Hand off](#hand-off).
- **Dispatched** with `Use the ledger skill on issue #N` → [Ledger runs](#ledger-runs).

`issue-coordinator.sh` drives ledger runs on one issue until it is complete or blocked; see [Scripts](#scripts).

## The ledger

```markdown
<!-- ledger:start -->
## Ledger
**Branch:** `issue-123-short-name`
**Base:** `integration/feature-x`
**Last run:** 2026-11-03T14:05:00Z

### Plan
3-6 sentences: the approach, the seams under test, and each key decision with its reason.

### Tasks
- [x] 1. Add the parser for X. Done when: `npm test -- parser` passes.
- [ ] 2. Wire X into the CLI. Done when: `cli x --help` lists the flag. (attempts: 1)
- [ ] 3. Verify. Done when: the branch is rebased onto the base, every acceptance criterion holds on the branch, and the full suite passes.

### Notes
- **Skills:** tdd at the seams in the plan.
- **Topic:** a fact the next run needs.
<!-- ledger:end -->
```

- **Branch** is where every run commits. **Base** is the branch it was cut from. The branch catches up by rebasing onto the base and lands on it by fast-forward.
- **Tasks** are bites: each one fits a fresh context, small enough to finish, check and commit in a single run. Each ends on a done-check a run can observe: a passing test, a command's output, a file that exists. Keep the list to 8 tasks or fewer. The last task is always Verify. The first unchecked task is the next one.
- **Notes** are the baton. Rewrite them whole on every write: keep file paths, commands, decisions with their reasons, gotchas, and dead ends with why they failed. Point at specs and ADRs by path or link instead of copying them, and at a commit by its subject line: a rebase rewrites hashes, and `git log --grep -F '<subject>'` finds the commit again. Delete whatever is superseded or now plain from the code. Stay under 800 words, as `- **Topic:** ...` bullets.
- **Last run** is stamped by the write script. Comments newer than it are human feedback no run has seen yet.
- The body outside the markers belongs to the human. Change the ledger only through the write script, which leaves that text as written.

## Scripts

All three live beside this file and use `gh`, so `GH_REPO=owner/repo` selects the repository.

- `read-ledger.sh <issue>` prints the title, the body with its ledger, and only the comments newer than **Last run** (all of them when there is no ledger yet).
- `write-ledger.sh <issue> <file>` takes a file holding the ledger contents without the markers. It re-reads the body, replaces only the marked section (or appends one), stamps **Last run**, and saves the issue.
- `issue-coordinator.sh <issue>` runs fresh headless ledger runs in the current directory until the issue is complete or blocked, then prints the final hand-back line. Its header lists the models, permissions and exit codes.

## Hand off

You are implementing an issue in one sitting, and one of these is true:

- after exploring, the issue plainly needs more than one sitting;
- the same check has failed twice on the same approach;
- your context has been compacted, so you are working from a summary.

1. **Commit** what you have on your branch, even if it is incomplete, with a message starting `wip:` and `git commit --no-verify`: a pre-commit hook's checks fail on unfinished work. Every other commit runs the hook.
2. **Write the ledger**. Branch is your branch, Base is the branch you were cut from. Tick the work already done as tasks. Split what remains into bites ending in Verify. The notes carry everything you learned, above all what failed and why.
3. **Hand back** `#N partial: <K> tasks left on <branch>` and stop.

## Ledger runs

1. **Read.** Run `read-ledger.sh`. Fold any new comments into the tasks or notes. Then branch:
   - no ledger yet → Plan.
   - an unchecked task → Work.
   - every task checked → hand back `complete`.
2. **Plan** (when no ledger exists). Read the issue's spec or parent, `GLOSSARY.md` and the ADRs in the area if they exist, and just enough code to split the work into bites. Copy any seams the spec agreed into the plan. Create the branch from the base you were given, or from the default branch. Write the ledger and hand back `planned`. The planning run ends here, so its exploration never weighs on a working run.
3. **Work.** Check out the ledger's branch. Do the first unchecked task and only that one, test-first with the tdd skill at the plan's seams when that skill is available. The task is done when its done-check passes. Commit. Then update the ledger: tick the task, rewrite the notes, append tasks you discovered, and amend the plan if a decision changed.
   - The done-check will not pass → leave the task unchecked, raise its attempts, and record in the notes what you tried and why it failed. At attempts 2, hand back `blocked`.
4. **Hand back** exactly one line, and nothing else:

```
#123 planned: 6 tasks on issue-123-short-name
#123 task 2/6 done: <what changed, 15 words or fewer>
#123 task 3/6 failed (attempt 1): <why>
#123 blocked on task 3: <what a human or a stronger model must decide>
#123 complete
```

Your run ends at the hand-back. The next unchecked task belongs to the next run.
