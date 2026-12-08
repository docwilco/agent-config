# A grilling page renders from its db, and mega-grill grills a batch of issues on a standing Board

On 2026-11-06 the operator asked for two things. First, a grilling page that keeps what they mark and has a Send button that makes the session act on it. Second, a page for grilling many issues at once, with one agent per issue and one **Section** per issue. The design was grilled in four rounds and confirmed the same day.

**The page.** The `grilling-form` template becomes one fixed renderer over the artifact's `db` capability.
- Questions, settled lines, answers and drafts all live in the db. Marks save as drafts while the operator types.
- The page is never republished during a grilling. A new round is a db write, and its Section redraws live through `onSnapshot`. Republishing reloads every open view, which would wipe typing in other Sections.
- Send saves the Section's answers to the db. It then calls `comments.sendToClaude` with a one-line comment anchored on the Section ("#46 round 2 sent"). That call is the only way a page can wake a Claude Code session, and it reaches only sessions that watch the artifact. The comment is the bell; the session reads the answers from the db.
- When `canSendToClaude` reports no session watching, Send is disabled with the reason. A copy box gives the Section's answers as a paste, as before.
- Every grilling uses this template. A design question in the chat is a page with one Section, driven by the session itself.

**mega-grill.** A user-invoked skill takes issue numbers or a triage bucket.
- The **Prompt hook** sends `/triage` to mega-grill when the prompt names several issues or a bucket, the same pattern as ADR 0008. A bare `/triage` lists the buckets as before and offers a mega-grill of them. `/triage` on one issue stays with triage.
- Each repo has one standing **Board**. Runs add Sections to it, and recorded Sections fold into a done list. The Board's link lives in the repo's `docs/agents/mega-grill.md`, written when the Board is first made. mega-grill watches the Board on start.
- A strip at the top lists every issue with its state (waiting on you, agent working, final check, confirmed, recorded) and any **Build slot** it holds. A Section's Send is locked while its agent works.

**A Section's life.**
1. The main session reads every issue and writes a paragraph that explains the problem in plain, casual words.
2. The main session sorts each issue as a **Simple issue** or a **Full issue**. A "grill this fully" button moves a Simple issue up.
3. Triage's gather and verify steps run: by the main session for a Simple issue, by the **Issue agent** for a Full issue. The first question is the triage outcome: category, state, the reasoning, and what verification found.
4. Grilling rounds follow only when the issue needs them.
5. When the issue's frontier is empty, its Section turns into the final check in place, with a Delivery list, Confirm and Send-a-correction.
6. Confirm is the go for exactly what the Delivery list names: issue body, brief, labels, triage comment, close, ADR and glossary lines. Building still waits for "build it".

**Issue agents.**
- One Issue agent runs per Full issue, on Fable, or on Opus once Fable is refused.
- Each Issue agent stays alive across rounds and is continued with SendMessage. It returns its rounds to the main session, which writes them to the db.
- Issue agents write no repo docs. At each confirm the main session records that issue, one issue at a time, and numbers the ADRs. Parallel agents would collide on the glossary and on ADR numbers.
- At most 8 Issue agents work at once. With more Full issues, the rest wait in a list with their paragraphs, and the operator ticks which to grill. "Switch in" on a waiting issue **Parks** an active one.
- A later session resumes a Board with fresh Issue agents that read the db and the issue.

**Builds.**
- An Issue agent that needs a build or a measurement ends its turn and asks for a Build slot. There are 3 Build slots.
- The main session grants a free slot by continuing the agent, or queues the request; the operator is not asked.
- The agent builds in a worktree of its own, with its own target directory. The worktree is made on its first request and removed when its issue is recorded. sccache, the rustc wrapper on the operator's box, warms the cold builds.
- Every slot sets `CARGO_BUILD_JOBS=3`, so at most 9 jobs run on 8 cores and 15 GB.

## Considered options

- **Questions in the page source, republished each round.** Rejected: each publish reloads every open view, including one where the operator is typing in another Section.
- **A wake-up with no paste fallback, or no wake-up at all.** Rejected: the paste covers the one case `sendToClaude` cannot, which is no session watching.
- **A page per run.** Rejected for the standing Board: one link per repo can live in a file every session reads.
- **Stopping a Parked agent.** Rejected: an idle agent costs no tokens. Switching back costs a prompt-cache read within the hour. A fresh agent would re-read the issue and the code anyway, and would lose why it asked what it asked.
- **A shared target directory per Build slot.** It would avoid cold builds, but it ties a slot's directory to whichever worktree holds the slot. Rejected in favour of a target directory per worktree, which sccache makes cheap.
- **Issue agents asking the operator for each build.** Rejected: build slots are machine scheduling, not a design decision.

## Consequences

- `/triage` reaches mega-grill only through the Prompt hook. Upstream triage's own steps stay as they are, so an upstream change in its buckets or steps needs a look.
- A Send from a page reaches only a session that watches it. A Board left open with no session behind it shows the copy box and the disabled Send.
- Up to 8 Issue agents and 3 builds can run at once. When an Issue agent asks for a slot, the asking ends its turn, so its next round waits for the grant.
