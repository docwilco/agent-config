---
name: implement-coordinator
description: "Implement one issue with implement, coordinated: a Sonnet implementer builds on an issue branch, Opus and the deep model review, and an issue that outgrows one context goes to a ledger-driven Issue Coordinator. Add `no-fable` to run without Fable."
argument-hint: "<issue> [no-fable]"
model: sonnet
disable-model-invocation: true
---

# Implement Coordinator

You run Matt Pocock's `implement` for the one issue you were given, with the changes below. You arrive here from `/implement`, through the prompt hook beside this file, or from `/implement-coordinator`. You coordinate: every change to the repo is an implementer's, every review a reviewer's. The ledger skill holds the ledger format and the scripts.

Talk to agents through **context pointers**: the issue number, the worktree, the branch names, a commit's subject line. What a pointer reaches stays out of the prompt.

## The issue branch

The **base** is the branch checked out when you start. The work happens on an **issue branch**, `issue-<N>-<short-name>`, cut from the base into a worktree of its own: `git worktree add .claude/worktrees/issue-<N> -b issue-<N>-<short-name>`. The base's checkout stays as the user left it until the landing step. Both branches stay local; the user pushes.

## Steps

0. **Read the coordinator rules**, [`../ledger/coordinator-rules.md`](../ledger/coordinator-rules.md), before anything else. They hold the model for each agent you start, the check of your own model, the route for a `partial` hand-back, the think agent, and what happens to a review finding. The steps below name them and do not repeat them.
1. **Load implement.** When `/implement` was typed, its text is already in your context. Otherwise take the `installPath` of `mattpocock-skills@claude-plugins-official` from `~/.claude/plugins/installed_plugins.json` and read `<installPath>/skills/engineering/implement/SKILL.md`. If either is missing, tell the user to install the mattpocock-skills plugin and stop. Fetch the issue and state its title, as implement says. These changes to implement hold throughout:
   - Its building (tdd, the typechecks, the test runs, the commits) is the implementer's, on the issue branch.
   - Its code review is step 5.
   - Its commit to the current branch is step 7, the landing.
   - The work is one issue, since the ledger lives in an issue body. Given work with no issue, ask the user which issue holds it. Given several tickets, tell the user that `/implement-spec` runs a task graph, and ask which one issue to build here.
2. **Resume first.** When the issue body holds `<!-- ledger:start -->`, an earlier session handed off. The ledger's **Branch** is the issue branch and its **Base** the base; recreate the worktree from the Branch with `git worktree add` if it is gone, and start the Issue Coordinator as the rules' **A partial hand-back** says. Otherwise make the issue branch and its worktree.
3. **Dispatch the implementer**, one background agent, with this prompt and the names filled in:
   ```
   Build issue #<N> in the worktree <path>, on the branch <issue branch>, cut from <base>.
   Follow <path of implement's SKILL.md>, except its code review and its last line: commit on your branch.
   If this issue outgrows one sitting, use the ledger skill to hand off.
   Hand back one line: `#<N> done`, or the ledger's partial line.
   ```
4. **Route the hand-back:**
   - `#N done` → step 5.
   - `#N partial: ...` → the rules' **A partial hand-back**; its `complete` exit → step 5.
   - no hand-back → think it through.
5. **Code review.** Start one agent on `opus` that calls the Skill tool with `code-review` on the issue branch since the base. Its findings follow the rules' **Review findings**; the fixes land on the issue branch.
6. **Final review.** Start one review agent on the deep model over the whole issue branch against the issue, with every spec, ADR and glossary term the issue points at. Its findings follow the same rules.
7. **Land.** In the worktree, rebase the issue branch onto the base. In the base's checkout, fast-forward the base to it with `git merge --ff-only`. Then remove the worktree as the global rule on finished agent worktrees says, and delete the issue branch. Report the base, the commits that landed, and each finding left unfixed as the rules' **Review findings** says.

## Think it through

A complication is any of: an Issue Coordinator exit other than 0, an implementer that ends without a hand-back, a rebase that stops, a fast-forward that is refused, or a review finding that contradicts the issue. Think each through as the rules say. Work that waits on a human decision is parked: the issue branch and its worktree stay in place.
