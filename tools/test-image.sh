#!/usr/bin/env bash
# Builds the app image and proves it serves. This is the day 8 deliverable's
# test: a Dockerfile that builds but does not run is not a deliverable.
set -u
cd "$(dirname "$0")/.."
IMAGE=notes:test
NET=notes-img-test
fails=0

cleanup() {
  docker rm -f notes-img-app notes-img-pg >/dev/null 2>&1
  docker network rm "$NET" >/dev/null 2>&1
}
trap cleanup EXIT
cleanup

echo "--- build ---"
if ! docker build -q -t "$IMAGE" app/ >/dev/null 2>&1; then
  echo "FAIL: image did not build"
  docker build -t "$IMAGE" app/ 2>&1 | tail -5
  exit 1
fi
echo "ok: image built"

echo "--- runs as non-root ---"
whoami_out=$(docker run --rm --entrypoint sh "$IMAGE" -c 'id -un' 2>/dev/null)
if [ "$whoami_out" = "root" ] || [ -z "$whoami_out" ]; then
  echo "FAIL: image runs as '$whoami_out', expected a non-root user"
  fails=$((fails + 1))
else
  echo "ok: runs as $whoami_out"
fi

echo "--- serves /health against a real postgres ---"
docker network create "$NET" >/dev/null
docker run -d --name notes-img-pg --network "$NET" \
  -e POSTGRES_PASSWORD=dev -e POSTGRES_USER=notes -e POSTGRES_DB=notes \
  postgres:16 >/dev/null
for _ in $(seq 1 30); do
  docker exec notes-img-pg pg_isready -U notes >/dev/null 2>&1 && break
  sleep 1
done
docker run -d --name notes-img-app --network "$NET" \
  -e DATABASE_URL="postgresql://notes:dev@notes-img-pg:5432/notes" \
  "$IMAGE" >/dev/null
health=""
for _ in $(seq 1 20); do
  health=$(docker run --rm --network "$NET" curlimages/curl:latest \
    -s --max-time 3 http://notes-img-app:8080/health 2>/dev/null)
  [ -n "$health" ] && break
  sleep 1
done
if [ "$health" = '{"status":"ok"}' ]; then
  echo "ok: /health returned $health"
else
  echo "FAIL: /health returned '$health', expected {\"status\":\"ok\"}"
  docker logs notes-img-app 2>&1 | tail -5
  fails=$((fails + 1))
fi

echo "--- size ---"
docker image ls "$IMAGE" --format '{{.Size}}'

echo "==="
if [ "$fails" -eq 0 ]; then echo "IMAGE TESTS PASS"; exit 0; fi
echo "IMAGE TESTS FAILED: $fails"; exit 1
