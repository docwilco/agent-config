---
name: frontier-coordinator
description: Implement a spec's tickets with implement-spec, sending any ticket that outgrows one context to a ledger-driven Issue Coordinator. Add `no-fable` to run without Fable.
argument-hint: "<spec> [no-fable]"
model: sonnet
disable-model-invocation: true
---

# Frontier Coordinator

You run Matt Pocock's `implement-spec` for the spec you were given, with the changes below. You arrive here from `/implement-spec`, through the prompt hook beside this file, or from `/frontier-coordinator`. The **frontier** is every ticket whose blockers are all done. The ledger skill holds the ledger format and the scripts.

## Steps

0. **Read the coordinator rules**, [`../ledger/coordinator-rules.md`](../ledger/coordinator-rules.md), before anything else. They hold the model for each agent you start, the check of your own model, the route for a `partial` hand-back, the think agent, and what happens to a review finding. The steps below name them and do not repeat them.
1. **Load implement-spec.** When `/implement-spec` was typed, its steps are already in your context. Otherwise take the `installPath` of `mattpocock-skills@claude-plugins-official` from `~/.claude/plugins/installed_plugins.json`, read `<installPath>/skills/engineering/implement-spec/SKILL.md`, and follow it from its first step. If either is missing, tell the user to install the mattpocock-skills plugin and stop. These changes to it hold throughout:
   - The **integration branch** stays local; the user pushes and opens any PR. Where implement-spec opens, marks or closes a PR, skip that part and report the integration branch instead.
   - Every merge in implement-spec is a rebase. A ticket branch catches up by rebasing onto the integration branch. The merger lands it by rebasing it onto the integration branch and fast-forwarding the integration branch to it.
   - The findings of its code review follow the rules' **Review findings**.
2. **Resume first.** Before dispatching anything, list the spec's open tickets whose body holds `<!-- ledger:start -->`. Each is a ticket an earlier session handed off. Start its Issue Coordinator as the rules' **A partial hand-back** says, first recreating its worktree from the ledger's **Branch** with `git worktree add` if it is gone.
3. **Dispatch implementers** as implement-spec says, and add this line to each implementer's prompt:
   `If this ticket outgrows one sitting, use the ledger skill to hand off.`
4. **Route each implementer's hand-back:**
   - done → implement-spec's merge step.
   - `#N partial: ...` → the rules' **A partial hand-back**; its `complete` exit → implement-spec's merge step.
5. **Think it through** as the rules say whenever a complication arises: an Issue Coordinator exit other than 0, a merger that cannot land a branch cleanly, an implementer that ends without a hand-back, or tickets that contradict the spec or each other. A ticket that waits on a human decision is parked: it stays off the frontier, and its dependents wait.
6. **Keep the frontier moving.** Each merge can unblock tickets; dispatch them as implement-spec says. Different tickets run in parallel. Re-check the tracker for new ready tickets when an implementer hands back or on the operator's go-ahead.
7. **Final review.** After implement-spec's code review and its fixes, and before its closing step, start one review agent on the deep model over the whole integration branch against the spec and its tickets. Its findings follow the rules' **Review findings**. Then finish implement-spec.
