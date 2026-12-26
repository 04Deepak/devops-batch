#!/usr/bin/env bash
# Runs as root. Creates the candidate's account, seeds the starting world,
# then hands over to them.
set -e

WHO="${STUDENT:-student01}"
MODE="${EXAM_MODE:-test}"

case "$MODE" in
  test|practice) ;;
  *) echo "EXAM_MODE must be test or practice, not '$MODE'" >&2; exit 2 ;;
esac

if ! id "$WHO" >/dev/null 2>&1; then
  useradd --create-home --shell /bin/bash --groups sudo "$WHO"
  echo "$WHO:devops" | chpasswd
fi

# Unlike the real server, sudo here does not ask for a password. The test is
# whether you know when you need sudo, not whether you can retype a password.
echo "$WHO ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/90-exam
chmod 440 /etc/sudoers.d/90-exam

HOMEDIR="$(getent passwd "$WHO" | cut -d: -f6)"

cat > /etc/exam.env <<EOF
export EXAM_MODE="$MODE"
export EXAM_WHO="$WHO"
export PATH="/opt/exam/bin:\$PATH"
EOF

cat > /etc/profile.d/00-exam.sh <<'EOF'
. /etc/exam.env
case $- in
  *i*)
    echo
    echo "Days 1 and 2 (Linux) practical. You are $EXAM_WHO on a throwaway machine."
    echo
    echo "  tasks       what you have to do"
    echo "  check       mark my work"
    if [ "$EXAM_MODE" = "practice" ]; then
      echo "  hint N      a nudge for task N"
      echo "  solution N  the answer to task N"
    fi
    echo "  reset       throw my work away and start clean"
    echo
    echo "Nothing here is shared and nothing survives the container, so there"
    echo "is nothing you can break that matters. Run tasks to begin."
    echo
    ;;
esac
EOF

# shellcheck source=/dev/null
. /opt/exam/tasks.sh
exam_seed "$WHO" "$HOMEDIR"

# Deliberately not exec. This shell stays as PID 1, so when the candidate
# kills the seeded sleep it gets reaped instead of sitting in ps aux as
# "[sleep] <defunct>", which looks to a beginner like the kill failed.
if [ "$#" -gt 0 ]; then
  su - "$WHO" -c "$*"
else
  su - "$WHO"
fi
