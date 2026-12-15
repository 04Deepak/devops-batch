#!/usr/bin/env bash
# Tests for tools/check-handout.sh
# A handout is unusable if a student cannot paste its commands. The checker
# must reject smart quotes, em dashes and line-continuations INSIDE fenced
# code blocks, and must leave prose alone.
set -u
CHECKER="$(dirname "$0")/check-handout.sh"
FIX="$(dirname "$0")/fixtures"
fails=0

expect_reject() {
  local file="$1" what="$2"
  if out=$(bash "$CHECKER" "$FIX/$file" 2>&1); then
    echo "FAIL: $file ($what) was accepted, should be rejected"
    fails=$((fails + 1))
  elif [ -z "$out" ]; then
    echo "FAIL: $file ($what) rejected but printed no offending line"
    fails=$((fails + 1))
  else
    echo "ok: rejected $file ($what)"
  fi
}

expect_accept() {
  local file="$1" what="$2"
  if out=$(bash "$CHECKER" "$FIX/$file" 2>&1); then
    echo "ok: accepted $file ($what)"
  else
    echo "FAIL: $file ($what) was rejected, should be accepted. Output: $out"
    fails=$((fails + 1))
  fi
}

expect_accept clean.md "plain ASCII commands"
expect_reject dirty-smartquote.md "smart quotes in a command"
expect_reject dirty-emdash.md "em dash in a command"
expect_reject dirty-continuation.md "trailing backslash continuation"
expect_accept prose-emdash.md "em dash in prose, commands clean"

echo "---"
if [ "$fails" -eq 0 ]; then
  echo "PASS: 5/5"
  exit 0
fi
echo "FAILED: $fails of 5"
exit 1
