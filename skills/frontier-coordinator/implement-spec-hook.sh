#!/usr/bin/env bash
# The prompt hook (ADR 0008): a UserPromptSubmit hook in ~/.claude/settings.json,
# placed by scripts/install.sh. When the operator types /implement-spec, it
# points the agent at this skill's SKILL.md, which changes implement-spec.
# The harness hands the prompt over as typed, so the slash command is visible.
# Whatever this prints on exit 0 joins the agent's context; other prompts get
# nothing, and so does every prompt when jq is missing or the input is unreadable.
set -euo pipefail
command -v jq >/dev/null || exit 0
first_line=$(jq -r '.prompt // ""' 2>/dev/null | head -n 1 || true)
if printf '%s\n' "$first_line" | grep -qE '^[[:space:]]*/(mattpocock-skills:)?implement-spec([[:space:]]|$)'; then
  skill_md="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/SKILL.md"
  printf 'Before following implement-spec, read %s and follow it alongside implement-spec. It changes implement-spec (models by role, rebasing, no push, the ledger hand-off, a deep-model final review) and wins wherever the two conflict.\n' "$skill_md"
fi
