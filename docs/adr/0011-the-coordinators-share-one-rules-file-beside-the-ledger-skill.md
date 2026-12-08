# The coordinators share one rules file, beside the ledger skill

ADR 0010 left a shared file for the two coordinator skills "for when a third coordinator appears", because "the shared text is three sentences". On 2026-11-20 both premises had moved, and the operator asked for the shared part.

- The **Deep model**'s fallback had a third copy, in `mega-grill`.
- The shared text had grown to about ten lines: the model table, the fallback, the check of the coordinator's own model, the route for a `partial` hand-back and the **Think agent**.
- A rule added to both skills that day (the verdict on a review finding is the Deep model's) already read differently in each. `frontier-coordinator` stated it for both reviews, `implement-coordinator` for the code review only. `implement-coordinator` filed an unfixed finding as an issue and gave the fix to a fresh implementer as a commit of its own; `frontier-coordinator` said neither.

**The file.** `skills/ledger/coordinator-rules.md` holds what the two share: the models, the partial hand-back, the Think agent and the review findings. Step 0 of each coordinator skill reads it before anything else. Each skill keeps what is its own: the upstream skill it changes, its branches, its list of complications and what it parks.

**Where it lives.** Beside the ledger skill. Both coordinators already lean on that directory for `issue-coordinator.sh`, and `scripts/install.sh` links only a directory that holds a `SKILL.md`, so a directory of its own would not reach `~/.claude/skills`.

**What changed in meaning.** The rules file is the union of the two skills, so `frontier-coordinator` gained three things: a fresh implementer fixes findings as a commit of their own, an implementer skips no finding itself, and a finding left unfixed is filed as an issue. A finding the Deep model rules drop is reported with the reason and is not filed: an issue for a finding ruled spurious is noise.

## Considered options

- **Merge the two skills.** Rejected: they change different upstream skills (`implement-spec`, `implement`) with different steps, and each prompt hook says "read this file". A merged file would branch at every step.
- **Stay as they were.** Rejected: the shared rules are the ones that govern cost and judgement, they are edited in pairs, and the first paired edit drifted the same day.
- **Share the plugin lookup too.** Left in each skill: the path and the skill name differ, and it is one sentence.

## Consequences

- A coordinator reads one more file at step 0. A change to a shared rule is a one-file edit.
- `mega-grill` still writes the Deep model's fallback itself; it is not a coordinator of implementers and reads whole without this file.
- The prompt hooks and `scripts/install.sh` are unchanged.
