#!/usr/bin/env bash
# Tests for triage-hook.sh: bash skills/mega-grill/triage-hook.test.sh
set -uo pipefail
hook="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/triage-hook.sh"
fails=0

run() { jq -n --arg p "$1" '{prompt: $p}' | bash "$hook"; }
expect() { # name, prompt, pattern ('' = no output)
  local out; out="$(run "$2")"
  if [ -z "$3" ]; then
    [ -z "$out" ] && echo "ok   $1" || { echo "FAIL $1: expected nothing, got: $out"; fails=$((fails + 1)); }
  else
    printf '%s' "$out" | grep -q -- "$3" && echo "ok   $1" || { echo "FAIL $1: expected /$3/, got: $out"; fails=$((fails + 1)); }
  fi
}

expect 'several issues go to mega-grill'      '/triage #46 #47'                           'mega-grill/SKILL.md'
expect 'bare numbers count too'               '/triage 12, 13 and 14'                      'mega-grill/SKILL.md'
expect 'the plugin-qualified name works'      '/mattpocock-skills:triage #3 #4'            'mega-grill/SKILL.md'
expect 'a named bucket goes to mega-grill'    '/triage the needs-triage ones'              'mega-grill/SKILL.md'
expect 'unlabeled is a bucket'                '/triage everything unlabeled'               'mega-grill/SKILL.md'
expect 'a bare triage offers a mega-grill'    '/triage'                                    'offer'
expect 'an overview offers a mega-grill'      '/triage show me what needs attention'       'offer'
expect 'one issue stays with triage'          '/triage #42'                                ''
expect 'a state move stays with triage'       '/triage move #42 to ready-for-agent'        ''
expect 'another command gets nothing'         '/implement-spec #46 #47'                    ''
expect 'a prompt that mentions triage later'  'please /triage #1 #2'                       ''
expect 'unreadable input gets nothing'        ''                                           ''
expect 'a bucket with a count goes to mega-grill' '/triage needs-info older than 30 days'  'mega-grill/SKILL.md'
expect 'a bucket with one #issue stays'       '/triage move #42 to needs-triage'           ''
expect 'pasted numbers below do not count'    $'/triage #5\nsee #6 and #7 for context'    ''

out="$(printf 'not json' | bash "$hook")"; status=$?
[ "$status" = 0 ] && [ -z "$out" ] && echo "ok   broken JSON exits 0 quietly" || { echo "FAIL broken JSON: status $status, out: $out"; fails=$((fails + 1)); }

[ "$fails" = 0 ] && echo "all passed" || { echo "$fails failed"; exit 1; }
