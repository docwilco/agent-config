#!/usr/bin/env bash
# The prompt hook's /implement half (ADR 0010): a UserPromptSubmit hook in
# ~/.claude/settings.json, placed by scripts/install.sh. When the operator
# types /implement, it points the agent at this skill's SKILL.md, which
# changes implement. /implement-spec is not this hook's: the name must end
# at a space or the line's end, and frontier-coordinator's hook takes that one.
# The harness hands the prompt over as typed, so the slash command is visible.
# Whatever this prints on exit 0 joins the agent's context; other prompts get
# nothing, and so does every prompt when jq is missing or the input is unreadable.
set -euo pipefail
command -v jq >/dev/null || exit 0
first_line=$(jq -r '.prompt // ""' 2>/dev/null | head -n 1 || true)
if printf '%s\n' "$first_line" | grep -qE '^[[:space:]]*/(mattpocock-skills:)?implement([[:space:]]|$)'; then
  skill_md="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/SKILL.md"
  printf 'Before following implement, read %s and follow it alongside implement. It changes implement (you coordinate; a Sonnet implementer builds on an issue branch, Opus and the deep model review, the ledger hand-off, landing by rebase, no push) and wins wherever the two conflict.\n' "$skill_md"
fi
