#!/usr/bin/env bash
# The prompt hook's question half: a UserPromptSubmit hook in
# ~/.claude/settings.json, placed by scripts/install.sh. When the typed prompt
# ends in a question mark, it puts the global file's rule for a question
# (global/AGENTS.md, Conversation) beside the prompt, where it outweighs a
# rule read once at the session's start. A slash command is not a question,
# whatever it ends in. Whatever this prints on exit 0 joins the agent's
# context; other prompts get nothing, and so does every prompt when jq is
# missing or the input is unreadable.
set -euo pipefail
command -v jq >/dev/null || exit 0
prompt=$(jq -r '.prompt // ""' 2>/dev/null || true)
if printf '%s' "$prompt" | grep -qE '^[[:space:]]*/'; then exit 0; fi
if printf '%s' "$prompt" | tr -d '\n' | grep -qE '\?[[:space:]]*$'; then
  printf 'This prompt asks. Answer from what you can read, then end the turn. Work waits for a go-ahead.\n'
fi
