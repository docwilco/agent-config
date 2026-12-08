#!/usr/bin/env bash
# Usage: read-ledger.sh <issue-number>
# Prints the issue title, its body (ledger included), and comments newer than the ledger's Last run.
set -euo pipefail
[ $# -eq 1 ] || { echo "usage: $0 <issue-number>" >&2; exit 2; }
gh issue view "$1" --json title,body,comments | python3 -c '
import json, re, sys
d = json.load(sys.stdin)
body = d.get("body") or ""
print("# " + d["title"] + "\n")
print(body)
m = re.search(r"<!-- ledger:start -->.*?\*\*Last run:\*\*\s*(\S+)", body, re.S)
since = m.group(1) if m else ""
new = [c for c in d.get("comments", []) if c["createdAt"] > since]
label = "since last run " + since if since else "(no ledger yet, all comments)"
print("\n---\n## Comments " + label)
if not new:
    print("(none)")
for c in new:
    print("\n### " + c["author"]["login"] + " at " + c["createdAt"] + "\n" + c["body"])
'
