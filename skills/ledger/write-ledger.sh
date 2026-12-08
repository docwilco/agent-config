#!/usr/bin/env bash
# Usage: write-ledger.sh <issue-number> <ledger-file>
# <ledger-file> holds the ledger contents WITHOUT the markers. Replaces only the marked
# section of the issue body (appending one if absent), stamps Last run, and saves the issue.
set -euo pipefail
[ $# -eq 2 ] || { echo "usage: $0 <issue-number> <ledger-file>" >&2; exit 2; }
tmp=$(mktemp)
trap 'rm -f "$tmp"' EXIT
gh issue view "$1" --json body -q .body > "$tmp"
python3 - "$tmp" "$2" <<'PY'
import re, sys, datetime
body_path, ledger_path = sys.argv[1], sys.argv[2]
body = open(body_path).read()
ledger = open(ledger_path).read().strip()
now = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
stamp = "**Last run:** " + now
if re.search(r"^\*\*Last run:\*\*.*$", ledger, re.M):
    ledger = re.sub(r"^\*\*Last run:\*\*.*$", lambda m: stamp, ledger, count=1, flags=re.M)
elif re.search(r"^## Ledger\s*$", ledger, re.M):
    ledger = re.sub(r"^## Ledger\s*$", lambda m: "## Ledger\n" + stamp, ledger, count=1, flags=re.M)
else:
    ledger = "## Ledger\n" + stamp + "\n\n" + ledger
start, end = "<!-- ledger:start -->", "<!-- ledger:end -->"
block = start + "\n" + ledger + "\n" + end
pat = re.compile(re.escape(start) + r".*?" + re.escape(end), re.S)
if pat.search(body):
    body = pat.sub(lambda m: block, body, count=1)
else:
    body = body.rstrip() + "\n\n" + block + "\n"
if len(body) > 65000:
    sys.exit("issue body would exceed GitHub's limit; prune the notes")
open(body_path, "w").write(body)
PY
gh issue edit "$1" --body-file "$tmp" >/dev/null
echo "ledger written to issue #$1"
