#!/usr/bin/env bash
# Validates the GitHub Actions workflows with actionlint, and proves the CI
# job's actual commands work against a Postgres service container.
set -u
cd "$(dirname "$0")/.."
fails=0

if [ ! -d .github/workflows ]; then
  echo "FAIL: no .github/workflows directory"
  exit 1
fi
shopt -s nullglob
flows=(.github/workflows/*.yml .github/workflows/*.yaml)
if [ ${#flows[@]} -eq 0 ]; then
  echo "FAIL: no workflow files found"
  exit 1
fi

echo "--- actionlint ---"
if command -v actionlint >/dev/null 2>&1; then
  if actionlint "${flows[@]}"; then
    echo "ok: ${#flows[@]} workflow file(s) valid"
  else
    echo "FAIL: actionlint reported problems"
    fails=$((fails + 1))
  fi
else
  echo "skip: actionlint not installed"
fi

echo "--- the CI job's commands, run for real ---"
NET=ci-selftest
docker rm -f ci-pg >/dev/null 2>&1
docker network rm "$NET" >/dev/null 2>&1
docker network create "$NET" >/dev/null
docker run -d --name ci-pg --network "$NET" \
  -e POSTGRES_PASSWORD=postgres -e POSTGRES_USER=postgres -e POSTGRES_DB=notes_test \
  postgres:16 >/dev/null
for _ in $(seq 1 30); do
  docker exec ci-pg pg_isready -U postgres >/dev/null 2>&1 && break
  sleep 1
done
out=$(docker run --rm --network "$NET" -v "$PWD/app:/app" -w /app \
  -e DATABASE_URL="postgresql://postgres:postgres@ci-pg:5432/notes_test" \
  python:3.12-slim bash -c \
  "pip install -q -r requirements.txt -r requirements-dev.txt && python -m pytest -q" 2>&1 | tail -3)
docker rm -f ci-pg >/dev/null 2>&1
docker network rm "$NET" >/dev/null 2>&1
if echo "$out" | grep -qE "[0-9]+ passed"; then
  echo "ok: $(echo "$out" | grep -oE '[0-9]+ passed.*')"
else
  echo "FAIL: the test command did not pass"
  echo "$out"
  fails=$((fails + 1))
fi

echo "--- the published image name is lowercase ---"
# GHCR rejects capitals in a repository name, and github.repository carries
# whatever capitals are in the owner's username (04Deepak, Deepak-root). A
# workflow that interpolates it straight into a tag fails for those students
# on their first merge to main.
if grep -qE 'ghcr\.io/\$\{\{ *github\.repository *\}\}' .github/workflows/build.yml; then
  echo "FAIL: build.yml tags an image with github.repository, which keeps the owner's capitals"
  fails=$((fails + 1))
fi

namestep=$(grep -E 'IMAGE=' .github/workflows/build.yml | head -1 | sed 's/^ *//')
if [ -z "$namestep" ]; then
  echo "FAIL: build.yml has no step that derives a lowercase image name"
  fails=$((fails + 1))
else
  envfile=$(mktemp)
  if GITHUB_REPOSITORY="04Deepak/devops-batch" GITHUB_ENV="$envfile"      bash -c "$namestep" >/dev/null 2>&1; then
    image=$(sed -n 's/^IMAGE=//p' "$envfile")
    if [ "$image" = "ghcr.io/04deepak/devops-batch" ]; then
      echo "ok: 04Deepak/devops-batch becomes $image"
    else
      echo "FAIL: expected ghcr.io/04deepak/devops-batch, got '$image'"
      fails=$((fails + 1))
    fi
    # Prove the result is a reference docker will actually accept. Any local
    # image will do as the source; naming a specific one made this fail the
    # day that image was not on the machine.
    src=$(docker image ls -q | head -1)
    if [ -z "$src" ]; then
      echo "FAIL: no local image to test a tag against"
      fails=$((fails + 1))
    elif docker image tag "$src" "$image:selftest" >/dev/null 2>&1; then
      docker image rm "$image:selftest" >/dev/null 2>&1
      echo "ok: docker accepts $image:selftest as a tag"
    else
      echo "FAIL: docker rejects '$image:selftest' as a tag"
      fails=$((fails + 1))
    fi
  else
    echo "FAIL: build.yml's image-name command did not run"
    fails=$((fails + 1))
  fi
  rm -f "$envfile"
fi

echo "==="
if [ "$fails" -eq 0 ]; then echo "WORKFLOW TESTS PASS"; exit 0; fi
echo "WORKFLOW TESTS FAILED: $fails"; exit 1
