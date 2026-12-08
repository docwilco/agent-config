#!/usr/bin/env bash
# The prompt hook's /triage half (ADR 0009): a UserPromptSubmit hook in
# ~/.claude/settings.json, placed by scripts/install.sh. It reads the prompt
# as typed and decides by what /triage names:
#   a bucket and no #-numbered issue                 -> mega-grill;
#   two or more issue numbers                         -> mega-grill;
#   no number and no bucket (the overview)            -> triage, plus an offer;
#   one issue number                                  -> triage alone.
# Only the command's own line counts: text pasted below it is not a request.
# With a bucket named, a bare number is a count ("older than 30 days"); only
# a #-number then names an issue.
# Whatever this prints on exit 0 joins the agent's context; every other
# prompt gets nothing, and so does every prompt when jq is missing or the
# input is unreadable.
set -euo pipefail
command -v jq >/dev/null || exit 0
prompt=$(jq -r '.prompt // ""' 2>/dev/null || true)
first_line=$(printf '%s\n' "$prompt" | head -n 1)
printf '%s\n' "$first_line" | grep -qE '^[[:space:]]*/(mattpocock-skills:)?triage([[:space:]]|$)' || exit 0

args=$(printf '%s\n' "$first_line" | sed -E 's#^[[:space:]]*/[^[:space:]]+##')
count() { printf '%s\n' "$args" | grep -oE "$1" | wc -l || true; }
bucket=false
printf '%s\n' "$args" | grep -qiE '\b(needs-triage|needs-info|unlabell?ed|untriaged)\b' && bucket=true
if $bucket; then numbers=$(count '#[0-9]+\b'); else numbers=$(count '(^|[^[:alnum:]_-])#?[0-9]+\b'); fi
skill_md="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/SKILL.md"

if [ "$numbers" -ge 2 ] || { [ "$numbers" -eq 0 ] && $bucket; }; then
  printf 'This /triage names a batch of issues: run it as a mega-grill. Read %s and follow it with the issues or bucket named; triage'"'"'s own steps for each issue run inside it.\n' "$skill_md"
elif [ "$numbers" -eq 0 ]; then
  printf 'After triage lists its buckets, offer to open them as a mega-grill: one page with a section per issue (%s).\n' "$skill_md"
fi
