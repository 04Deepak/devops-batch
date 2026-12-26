#!/usr/bin/env bash
# Dispatcher. This container never gives you a shell: you work in your own
# terminal, and this only reads the state your commands left behind.
set -u

export EXAM_WHO="${STUDENT:-student01}"
export EXAM_MODE="${EXAM_MODE:-test}"
export EXAM_WORK="${EXAM_WORK:-/work}"

case "$EXAM_MODE" in
  test|practice) ;;
  *) echo "EXAM_MODE must be test or practice, not '$EXAM_MODE'" >&2; exit 2 ;;
esac

cmd="${1:-tasks}"
[ "$#" -gt 0 ] && shift

case "$cmd" in
  tasks|check|hint|solution) ;;
  *)
    echo "Usage: tasks | check | hint <n> | solution <n>" >&2
    exit 2
    ;;
esac

if ! docker version >/dev/null 2>&1; then
  cat >&2 <<'TXT'

This container cannot reach Docker on your laptop. The run command needs

  -v /var/run/docker.sock:/var/run/docker.sock

so that it can see the containers and images you made. Check the command in
the README and try again.
TXT
  exit 3
fi

if [ "$cmd" = "check" ] && [ ! -d "$EXAM_WORK" ]; then
  cat >&2 <<'TXT'

Your repository is not mounted, so the Dockerfile tasks cannot be marked.
The run command needs

  -v "$PWD":/work

run from inside your notes-app clone.
TXT
  exit 3
fi

exec "/opt/exam/bin/$cmd" "$@"
