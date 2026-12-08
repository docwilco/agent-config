---
name: mega-grill
description: Grill a batch of issues on one standing page per repo, a section per issue, an agent per issue that needs design decisions.
argument-hint: "<issue numbers | bucket>"
disable-model-invocation: true
---

# Mega-grill

You are the main session. You keep the repo's **Board**, sort the issues, run the **Issue agents**, hand out **Build slots**, and record what the operator confirms. ADR 0009 in agent-config has the design and its reasons. You arrive here from `/mega-grill`, or from `/triage` through the prompt hook beside this file.

## 1. Load what this runs on

- The `grilling-form` skill: the page, its db, the round format, and what a Send carries. Everything below uses its terms.
- The `issue-habits` skill.
- Triage: take the `installPath` of `mattpocock-skills@claude-plugins-official` from `~/.claude/plugins/installed_plugins.json` and read `<installPath>/skills/engineering/triage/SKILL.md` and its `AGENT-BRIEF.md`. Its gather, verify and outcome steps run per issue inside this skill; its "recommend and wait for direction" becomes the section's first question.

## 2. The Board

`docs/agents/mega-grill.md` in the repo holds the Board's link.

- **Present:** watch it with `ArtifactComments` `watch` and its `url`, then read `board/meta`, `sections` and `sends` and resume (step 9).
- **Absent:** make the page as grilling-form says, titled `<repo> mega-grill`. Write `board/meta` with `title`, `eyebrow: "<repo> · mega-grill"`, `intro`, `cap: 8` and `slots: {"1": null, "2": null, "3": null}`. Write `docs/agents/mega-grill.md`: the link and one line saying it is the repo's mega-grill Board. Commit it with the checkpoint skill.

**Done when:** the watch listing shows the Board with auto-replies armed.

## 3. Read and sort

For every issue named, or every issue in the named bucket (triage's buckets):

1. Read it with `gh issue view --comments`, and glance at the code it names.
2. Write its `paragraph`, as grilling-form's "A round" says.
3. Sort it. A **Simple issue** has a triage outcome that is plain without questions: a duplicate, already built, a clear bug whose steps reproduce, or a request already rejected in `.out-of-scope/`. Every other issue is a **Full issue**.
4. Its section: `id` the issue number, `label` `#<n>`, `title`, `url`, `order`, `sort`, `paragraph`, and `state` `working`, or `queued` for a Full issue that finds no room.

Room is `cap` minus the Full issues already `working`, `you`, `final` or `confirmed`. Write every section in one `ArtifactData` `batch`. Put the Board link in the chat with one line: how many issues, how many simple, full and waiting. When any wait, say the operator picks them on the page.

**Done when:** every issue has a section in the db.

## 4. Simple issues

You run triage's gather and verify yourself, then write round 1. Its first question is the **triage question**, code `T`: the triage outcome, with category and state as the options, the reasoning, and what verification found. Every section opens with it, an Issue agent's too. Once it is answered, write the final check; its Delivery list names each write (labels, the triage comment with triage's AI disclaimer, a close, an `.out-of-scope/` entry).

A `grill-fully` Send moves it to `sort: "full"`: start its Issue agent when there is room, else set it `queued`.

**Done when:** every Simple issue's section is waiting on the operator, or moved to an agent.

## 5. Issue agents

Start one per Full issue with room, in the background: the Agent tool with `name: "grill-<n>"`, the **Deep model** as `model` (`fable`; once Fable is refused, `opus` for that agent and every one after it, told to the operator once), and as prompt [`issue-agent.md`](issue-agent.md) with its placeholders filled: `{N}`, `{REPO}` (owner/name), `{REPO_DIR}`, `{GRILLING_FORM}` (the grilling-form skill's directory), `{MEGA_GRILL}` (this skill's directory), `{TRIAGE_DIR}` and `{SCRATCH}`. Its scratch directory is `<scratchpad>/mega-grill/<n>/`.

Each turn of an Issue agent ends with one of these lines:

| Last line | You do |
| --- | --- |
| `round <k> ready: <file>` | `check-section.js` on the file, then write it to `sections/<n>`; reply in the section's thread when it has one |
| `final ready: <file>` | the same; the file has `state: "final"` |
| `build slot needed: <what and why>` | step 6 |
| `slot <s> released`, then a round or final line | free the slot (step 6), then that line |

A Send of `answers` or `correction` for a Full issue, handled as grilling-form says: continue `grill-<n>` with SendMessage, passing the send's `kind`, `round` and `text`. A failed check goes back to the agent with the check's output.

**Done when:** every Full issue with room has a running agent, and every line an agent ended on is acted on.

## 6. Build slots

Three slots live in `board/meta.slots`; you grant them alone, and the operator is not asked. Grant the first free slot: write the issue number into it as a string, then continue the agent with `slot <s> is yours`. With none free, queue the request, first come first served; the agent waits idle. A released slot goes to the next in the queue.

## 7. Board-wide Sends

Sends with `section: "_board"` carry these:

- `select` with `ids`, each `queued` or `parked`: as far as room allows, start an Issue agent for each queued one and switch each parked one in, as `switch-in` does.
- `switch-in` with `id` and `park`: the issue named in `park` gets `state: "parked"`, and its agent is left idle with its context (a **Parked** agent does not count toward the cap). A slot it holds is freed. Then switch `id` in: a Parked agent of this session is continued ("switched back in; your section is as the db shows"); any other starts fresh, as step 9 does.

A `park` Send comes from the button at the top of a Full issue's own section, with that issue as its `section`. Park it as `switch-in` parks one, and set its `order` above every other section's, so it is last in the waiting list. Nothing is switched in; the room it leaves is the operator's to fill.

Reply in the thread in one line.

**Done when:** the Board's strip shows every issue named in the Send in its new state.

## 8. Confirm

A `confirm` Send is the go for exactly what that issue's Delivery list names. Set `state: "confirmed"`. Record issues one at a time, in the order their confirms arrived:

1. Ask the agent for its drafts (a Simple issue's drafts are yours).
2. Make every write on the list: issue body, agent brief, labels, triage comment, close, `.out-of-scope/` entry; then the repo docs through the `domain-modeling` skill, numbering an ADR at the moment you write it. Commit with the checkpoint skill.
3. Set `state: "recorded"` and resolve the section's thread.
4. Remove the agent's worktree, if it made one, as the global rule on finished agent worktrees says.

Building waits for an explicit "build it".

**Done when:** every write on the Delivery list is made and the section shows recorded.

## 9. Resuming

A later session reaches the Board through `docs/agents/mega-grill.md` and watches it. Agents from an earlier session are gone. For each Full issue in `working`, `you` or `final`, start a fresh Issue agent whose prompt adds: "Resume: your section is `sections/<n>` in the Board's db; its rounds, settled lines and the last Send (`sends/<n>`) are there. Read them before anything else." Any document left in `sends` is handled as grilling-form says. A `confirmed` section is recorded from step 8; when the agent's drafts are gone with its scratch directory, a fresh agent drafts them again from the final check.

**Done when:** every section in `working`, `you`, `final` or `confirmed` has an agent or is being recorded.
