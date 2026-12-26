#!/usr/bin/env bash
# The days 7 and 8 practical, wrapped so nobody has to retype the mounts.
# Run it from inside your notes-app clone.
#
#   ./exam78.sh                 what you have to do
#   ./exam78.sh check           mark my work
#   ./exam78.sh hint 4          a nudge (practice mode only for solutions)
#
# Set your own name first, so the marking knows whose work it is:
#   export STUDENT=yourname
set -eu

IMAGE="${EXAM_IMAGE:-devops-docker-test}"
WHO="${STUDENT:-student01}"
MODE="${EXAM_MODE:-test}"

if [ ! -f Dockerfile ] && [ "${1:-tasks}" = "check" ]; then
  echo "There is no Dockerfile here. Run this from inside your notes-app clone." >&2
fi

exec docker run --rm \
  -e STUDENT="$WHO" \
  -e EXAM_MODE="$MODE" \
  -v /var/run/docker.sock:/var/run/docker.sock \
  -v "$PWD":/work \
  --add-host=host.docker.internal:host-gateway \
  "$IMAGE" "$@"
