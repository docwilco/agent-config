#!/usr/bin/env bash
# issue-coordinator.sh <issue-number>
#
# The Issue Coordinator: runs fresh headless ledger runs (`claude -p`) on one issue, in the
# current directory, until the ledger reports complete or blocked. Run it inside the issue's
# worktree, on the ledger's branch. Progress goes to stderr; the final hand-back line goes to stdout.
#
# Models: a planning run uses LEDGER_STRONG_MODEL (default opus); working runs use
# LEDGER_WORK_MODEL (default sonnet). A blocked task gets one retry on the strong model.
#
# Permissions: a headless run cannot answer prompts, so every tool it needs must be allowed.
# Defaults cover file tools, git, gh issue and the ledger scripts. Add your test and build
# commands through LEDGER_ALLOWED_TOOLS, comma-separated:
#   LEDGER_ALLOWED_TOOLS='Bash(npm test *),Bash(npx tsc *)'
# Allow rules in the repo's .claude/settings.json apply as well.
# `git push` is denied: the operator pushes by hand.
#
# Other knobs: LEDGER_MAX_RUNS (default 20), LEDGER_LOG_DIR (default $TMPDIR/ledger-<issue>),
# GH_REPO=owner/repo to pick the repository.
#
# Exit codes: 0 complete, 3 blocked, 4 run limit reached, 5 runs stopped producing hand-backs.
set -uo pipefail
[ $# -eq 1 ] || { echo "usage: $0 <issue-number>" >&2; exit 2; }
n=${1#\#}
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
strong=${LEDGER_STRONG_MODEL:-opus}
work=${LEDGER_WORK_MODEL:-sonnet}
max=${LEDGER_MAX_RUNS:-20}
logs=${LEDGER_LOG_DIR:-${TMPDIR:-/tmp}/ledger-$n}
mkdir -p "$logs"
allowed=(Read Edit Write Glob Grep Skill "Bash(git *)" "Bash(gh issue *)"
         "Bash($here/read-ledger.sh *)" "Bash($here/write-ledger.sh *)")
if [ -n "${LEDGER_ALLOWED_TOOLS:-}" ]; then
  IFS=, read -ra extra <<< "$LEDGER_ALLOWED_TOOLS"
  for rule in "${extra[@]}"; do
    rule=$(printf '%s' "$rule" | sed 's/^ *//; s/ *$//')
    [ -n "$rule" ] && allowed+=("$rule")
  done
fi

if gh issue view "$n" --json body -q .body | grep -q '<!-- ledger:start -->'; then
  model=$work
else
  model=$strong
fi

misses=0
for i in $(seq 1 "$max"); do
  log="$logs/run-$i.txt"
  echo "[issue-coordinator] #$n run $i on $model (log: $log)" >&2
  printf 'Use the ledger skill on issue #%s.\n' "$n" |
    claude -p --model "$model" --allowedTools "${allowed[@]}" --disallowedTools "Bash(git push *)" > "$log" 2>&1
  line=$(grep -E "^#$n " "$log" | tail -1)
  if [ -z "$line" ]; then
    misses=$((misses + 1))
    echo "[issue-coordinator] run $i gave no hand-back line" >&2
    [ "$misses" -ge 2 ] && { echo "#$n stopped: two runs without a hand-back, see $logs"; exit 5; }
    continue
  fi
  misses=0
  echo "[issue-coordinator] $line" >&2
  verb=$(printf '%s\n' "$line" | awk '{print $2}')
  case "$verb" in
    complete) echo "$line"; exit 0 ;;
    blocked)
      if [ "$model" = "$strong" ]; then echo "$line"; exit 3; fi
      model=$strong ;;
    *) model=$work ;;
  esac
done
echo "#$n stopped: $max runs without completing, see $logs"
exit 4
