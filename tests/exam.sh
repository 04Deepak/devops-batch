#!/usr/bin/env bash
# Both practicals, on your own laptop. No server, nobody else: you build
# them, you sit them, you mark them.
#
#   ./tests/exam.sh                 a menu
#   ./tests/exam.sh linux           days 1 and 2, test mode
#   ./tests/exam.sh linux practice  days 1 and 2, with hints and answers
#   ./tests/exam.sh docker          days 7 and 8, the task sheet
#   ./tests/exam.sh docker check    days 7 and 8, mark my work
set -u

START_DIR="$PWD"
cd "$(dirname "$0")/.." || exit 1
REPO="$PWD"

LINUX_IMAGE=devops-linux-test
DOCKER_IMAGE=devops-docker-test
NAME_FILE="$HOME/.devops-exam-name"

case "$(uname -s)" in
  Darwin) PLATFORM=mac ;;
  Linux)
    if grep -qi microsoft /proc/version 2>/dev/null; then PLATFORM=wsl; else PLATFORM=linux; fi
    ;;
  *) PLATFORM=other ;;
esac

require_docker() {
  docker version >/dev/null 2>&1 && return 0
  echo
  echo "Docker is not answering, so nothing can run yet."
  case "$PLATFORM" in
    mac)
      echo "Open Docker Desktop (Cmd+Space, type Docker, Enter) and wait for"
      echo "the whale in the menu bar to stop moving. Then try again."
      ;;
    wsl)
      echo "Start Docker Desktop in Windows. Then open its Settings, go to"
      echo "Resources, then WSL integration, and make sure this distribution"
      echo "is ticked. Then try again."
      ;;
    *)
      echo "Start the Docker daemon, then try again."
      ;;
  esac
  echo
  exit 1
}

whoami_for_exam() {
  if [ -n "${STUDENT:-}" ]; then echo "$STUDENT"; return; fi
  if [ -s "$NAME_FILE" ]; then cat "$NAME_FILE"; return; fi
  printf 'Your name, one word, no spaces: ' >&2
  read -r entered
  entered="$(printf '%s' "$entered" | tr -cd 'A-Za-z0-9._-')"
  [ -z "$entered" ] && entered=student
  printf '%s' "$entered" > "$NAME_FILE"
  echo "$entered"
}

build_if_missing() {
  docker image inspect "$1" >/dev/null 2>&1 && return 0
  echo
  echo "Building $1. This happens once and takes a minute."
  echo
  if ! docker build -t "$1" "$2"; then
    echo
    echo "That build failed. You need to be online the first time."
    exit 1
  fi
}

# Days 7 and 8 mark the Dockerfile in your notes-app clone, so the script
# has to know where that is. Being in it already is the normal case.
find_workdir() {
  if [ -f "$START_DIR/app.py" ]; then echo "$START_DIR"; return 0; fi
  if [ -f "$HOME/notes-app/app.py" ]; then echo "$HOME/notes-app"; return 0; fi
  printf 'Where is your notes-app clone? [~/notes-app] ' >&2
  read -r entered
  [ -z "$entered" ] && entered="$HOME/notes-app"
  case "$entered" in "~"*) entered="$HOME${entered#\~}" ;; esac
  if [ ! -f "$entered/app.py" ]; then
    echo "There is no app.py in $entered, so that is not your clone." >&2
    return 1
  fi
  echo "$entered"
}

run_linux() {
  local mode="$1" name
  name="$(whoami_for_exam)"
  require_docker
  build_if_missing "$LINUX_IMAGE" "$REPO/tests/linux-days-1-2"
  docker rm -f "exam-$name" >/dev/null 2>&1
  exec docker run --rm -it --name "exam-$name" \
    -e STUDENT="$name" -e EXAM_MODE="$mode" "$LINUX_IMAGE"
}

run_docker() {
  local mode="$1" name work
  shift
  name="$(whoami_for_exam)"
  require_docker
  build_if_missing "$DOCKER_IMAGE" "$REPO/tests/docker-days-7-8"
  work="$(find_workdir)" || exit 1
  exec docker run --rm \
    -e STUDENT="$name" -e EXAM_MODE="$mode" \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "$work":/work \
    --add-host=host.docker.internal:host-gateway \
    "$DOCKER_IMAGE" "$@"
}

menu() {
  cat <<'TXT'

DevOps batch practicals. Everything runs on this laptop.

  1  Days 1 and 2 (Linux)   sit the test
  2  Days 1 and 2 (Linux)   practice, with hints and answers
  3  Days 7 and 8 (Docker)  show me the tasks
  4  Days 7 and 8 (Docker)  mark my work
  5  Days 7 and 8 (Docker)  practice, with hints and answers
  q  quit

TXT
  printf 'Which one? '
  read -r choice
  case "$choice" in
    1) run_linux test ;;
    2) run_linux practice ;;
    3) run_docker test tasks ;;
    4) run_docker test check ;;
    5) run_docker practice tasks ;;
    q|Q|"") exit 0 ;;
    *) echo "Pick 1 to 5, or q."; exit 2 ;;
  esac
}

case "${1:-}" in
  "") menu ;;
  linux)
    case "${2:-test}" in
      test|practice) run_linux "${2:-test}" ;;
      *) echo "Usage: exam.sh linux [practice]"; exit 2 ;;
    esac
    ;;
  docker)
    shift
    case "${1:-tasks}" in
      practice) run_docker practice tasks ;;
      tasks|check) run_docker "${EXAM_MODE:-test}" "${1:-tasks}" ;;
      # Asking for the answer is asking for practice mode; nobody is
      # invigilating this, so there is no one to hide it from but yourself.
      solution) run_docker practice "$@" ;;
      hint) run_docker "${EXAM_MODE:-test}" "$@" ;;
      *) echo "Usage: exam.sh docker [tasks|check|practice|hint N|solution N]"; exit 2 ;;
    esac
    ;;
  *)
    echo "Usage: exam.sh [linux [practice] | docker [tasks|check|practice]]"
    exit 2
    ;;
esac
