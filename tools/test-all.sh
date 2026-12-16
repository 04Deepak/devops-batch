#!/usr/bin/env bash
# The project suite: the checker's own tests, then the checker over every
# handout and session guide in days/.
set -u
cd "$(dirname "$0")/.."
fails=0

bash tools/test-check-handout.sh || fails=$((fails + 1))

echo "--- checking student-facing documents ---"
shopt -s nullglob
files=(days/*/*.md app/*.md)
if [ ${#files[@]} -eq 0 ]; then
  echo "no handouts yet"
else
  for f in "${files[@]}"; do
    if bash tools/check-handout.sh "$f"; then
      echo "ok: $f"
    else
      echo "FAIL: $f"
      fails=$((fails + 1))
    fi
  done
fi

echo "==="
if [ "$fails" -eq 0 ]; then
  echo "SUITE PASS"
  exit 0
fi
echo "SUITE FAILED: $fails"
exit 1
