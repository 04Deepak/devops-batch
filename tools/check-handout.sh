#!/usr/bin/env bash
# Rejects a handout whose fenced commands cannot be safely pasted into a
# terminal by a beginner: smart quotes, dashes that are not hyphens, and
# commands broken across lines with a trailing backslash. Prose is not
# checked; only what is inside a fenced code block.
set -u

file="${1:-}"
if [ -z "$file" ]; then
  echo "usage: check-handout.sh <markdown-file>" >&2
  exit 2
fi
if [ ! -f "$file" ]; then
  echo "no such file: $file" >&2
  exit 2
fi

LC_ALL=C awk '
  /^[[:space:]]*```/ { inblock = !inblock; next }
  !inblock { next }
  {
    bad = ""
    if (index($0, "\342\200\230") || index($0, "\342\200\231")) bad = "smart single quote"
    else if (index($0, "\342\200\234") || index($0, "\342\200\235")) bad = "smart double quote"
    else if (index($0, "\342\200\224")) bad = "em dash"
    else if (index($0, "\342\200\223")) bad = "en dash"
    else if (index($0, "\302\240")) bad = "non-breaking space"
    else if ($0 ~ /\\[[:space:]]*$/) bad = "trailing backslash continuation"
    if (bad != "") {
      printf "%s:%d: %s\n  %s\n", FILENAME, FNR, bad, $0
      found = 1
    }
  }
  END { exit (found ? 1 : 0) }
' "$file"
