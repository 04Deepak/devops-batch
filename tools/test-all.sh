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

# The kubernetes stage starts a cluster, imports an image, applies the
# manifests and installs the chart, so the whole suite takes a few minutes.
if [ -d manifests ]; then
  echo "--- kubernetes ---"
  if bash tools/with-cluster.sh > /tmp/cluster-test.log 2>&1; then
    echo "ok: manifests apply to a real cluster and the app serves /health"
  else
    echo "FAIL: cluster tests"
    tail -10 /tmp/cluster-test.log
    fails=$((fails + 1))
  fi
fi

if [ -d .github/workflows ]; then
  echo "--- workflows ---"
  if bash tools/test-workflows.sh > /tmp/workflow-test.log 2>&1; then
    echo "ok: workflows lint and the CI commands pass for real"
  else
    echo "FAIL: workflow tests"
    tail -8 /tmp/workflow-test.log
    fails=$((fails + 1))
  fi
fi

if [ -f app/compose.yaml ]; then
  echo "--- compose ---"
  if bash tools/test-compose.sh > /tmp/compose-test.log 2>&1; then
    echo "ok: stack comes up, reaches the db by name, data survives a restart"
  else
    echo "FAIL: compose tests"
    tail -8 /tmp/compose-test.log
    fails=$((fails + 1))
  fi
fi

if [ -f app/Dockerfile ]; then
  echo "--- image ---"
  if bash tools/test-image.sh > /tmp/image-test.log 2>&1; then
    echo "ok: image builds, runs non-root and serves /health"
  else
    echo "FAIL: image tests"
    tail -8 /tmp/image-test.log
    fails=$((fails + 1))
  fi
fi

echo "==="
if [ "$fails" -eq 0 ]; then
  echo "SUITE PASS"
  exit 0
fi
echo "SUITE FAILED: $fails"
exit 1
