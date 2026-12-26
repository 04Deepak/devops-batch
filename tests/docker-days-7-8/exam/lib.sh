#!/usr/bin/env bash
# Shared helpers for the exam harness. Sourced by every command in bin/.

EXAM_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
. "$EXAM_DIR/tasks.sh"

MODE="${EXAM_MODE:-test}"

# value_of t3_title -> the string in that variable, empty if unset
value_of() {
  local name="$1"
  printf '%s' "${!name}"
}

task_exists() {
  case " $TASK_IDS " in
    *" $1 "*) return 0 ;;
    *) return 1 ;;
  esac
}

task_count() {
  set -- $TASK_IDS
  echo $#
}

# Prints the task list. Pass "hints" to include the hint lines.
print_tasks() {
  local with_hints="$1" id
  echo
  echo "$EXAM_TITLE"
  echo "Mode: $MODE. $(task_count) tasks. Pass mark: $PASS_MARK."
  echo
  for id in $TASK_IDS; do
    printf '%2s. %s\n' "$id" "$(value_of "t${id}_title")"
    printf '    %s\n' "$(value_of "t${id}_prompt")"
    if [ "$with_hints" = "hints" ]; then
      printf '    Hint: %s\n' "$(value_of "t${id}_hint")"
    fi
    echo
  done
}

# Runs every check and prints a report. Exit status 0 only if the score
# reaches the pass mark.
run_check() {
  local id passed=0 total=0 reason status
  echo
  echo "$EXAM_TITLE"
  [ -n "$EXAM_WHO" ] && echo "Candidate: $EXAM_WHO"
  echo
  for id in $TASK_IDS; do
    total=$((total + 1))
    reason="$("t${id}_check" 2>&1)"
    status=$?
    if [ $status -eq 0 ]; then
      passed=$((passed + 1))
      printf '%2s. PASS  %s\n' "$id" "$(value_of "t${id}_title")"
    else
      printf '%2s. FAIL  %s\n' "$id" "$(value_of "t${id}_title")"
      [ -n "$reason" ] && printf '          %s\n' "$reason"
    fi
  done
  echo
  echo "Score: $passed/$total   Pass mark: $PASS_MARK"
  if [ "$passed" -ge "$PASS_MARK" ]; then
    echo "RESULT: PASS"
    return 0
  fi
  echo "RESULT: NOT YET"
  return 1
}
