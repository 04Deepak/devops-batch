#!/usr/bin/env bash
# Proves both practicals still work, by marking twice: once on a machine
# where nothing has been done, where every task must fail, and once after
# the reference solution has been applied, where every task must pass.
#
# A paper that nobody has ever passed is not a paper, it is a guess; and one
# that passes an untouched machine is worse than none at all.
set -u
cd "$(dirname "$0")/.."
fails=0

WORK="$PWD/.exam-verify-run"
LINUX_IMAGE=devops-linux-test:verify
DOCKER_IMAGE=devops-docker-test:verify

cleanup() {
  docker rm -f exam-web exam-db exam-app >/dev/null 2>&1
  docker network rm exam-net >/dev/null 2>&1
  docker volume rm examdata >/dev/null 2>&1
  docker image rm -f exam-notes:v1 >/dev/null 2>&1
  rm -rf "$WORK"
}
trap cleanup EXIT
cleanup

# Just the "Score: 7/12" part: the printed line carries the pass mark after
# it, which is not what is being compared.
score_line() { grep -Eo 'Score: [0-9]+/[0-9]+' <<<"$1" | head -1; }

expect_score() {
  local label="$1" want="$2" output="$3" got
  got="$(score_line "$output")"
  if [ "$got" = "Score: $want" ]; then
    echo "ok: $label scored $want"
    return 0
  fi
  echo "FAIL: $label expected 'Score: $want' and got '${got:-no score at all}'"
  echo "$output" | tail -20
  return 1
}

# --- preflight ------------------------------------------------------------

if ! docker version >/dev/null 2>&1; then
  echo "FAIL: docker is not running"
  exit 1
fi

for p in 8091 8093; do
  if lsof -nP -iTCP:"$p" -sTCP:LISTEN >/dev/null 2>&1; then
    echo "FAIL: port $p is already in use, and the days 7-8 paper needs it"
    exit 1
  fi
done

# --- days 1 and 2 ---------------------------------------------------------

echo "--- building the days 1-2 paper ---"
if ! docker build -q -t "$LINUX_IMAGE" tests/linux-days-1-2 >/dev/null; then
  echo "FAIL: the days 1-2 image does not build"
  exit 1
fi

echo "--- days 1-2: an untouched machine ---"
out="$(docker run --rm "$LINUX_IMAGE" check 2>&1)"
expect_score "days 1-2 untouched" "0/12" "$out" || fails=$((fails + 1))

echo "--- days 1-2: the reference answer ---"
out="$(docker run --rm -v "$PWD/tests/linux-days-1-2/solutions:/solutions:ro" \
  "$LINUX_IMAGE" "bash /solutions/solve.sh >/dev/null 2>&1 && check" 2>&1)"
expect_score "days 1-2 solved" "12/12" "$out" || fails=$((fails + 1))

# --- days 7 and 8 ---------------------------------------------------------

echo "--- building the days 7-8 paper ---"
if ! docker build -q -t "$DOCKER_IMAGE" tests/docker-days-7-8 >/dev/null; then
  echo "FAIL: the days 7-8 image does not build"
  exit 1
fi

run_docker_paper() {
  docker run --rm \
    -v /var/run/docker.sock:/var/run/docker.sock \
    -v "$WORK":/work \
    --add-host=host.docker.internal:host-gateway \
    "$DOCKER_IMAGE" check 2>&1
}

echo "--- days 7-8: a laptop where nothing has been done ---"
mkdir -p "$WORK"
out="$(run_docker_paper)"
expect_score "days 7-8 untouched" "0/10" "$out" || fails=$((fails + 1))

echo "--- days 7-8: the reference answer, done for real ---"
if ! bash tests/docker-days-7-8/solutions/solve.sh "$WORK" "$PWD/app" >/tmp/exam-solve.log 2>&1; then
  echo "FAIL: the days 7-8 reference answer did not run"
  tail -15 /tmp/exam-solve.log
  fails=$((fails + 1))
else
  out="$(run_docker_paper)"
  expect_score "days 7-8 solved" "10/10" "$out" || fails=$((fails + 1))
fi

echo "==="
if [ "$fails" -eq 0 ]; then
  echo "PRACTICALS PASS"
  exit 0
fi
echo "PRACTICALS FAILED: $fails"
exit 1
