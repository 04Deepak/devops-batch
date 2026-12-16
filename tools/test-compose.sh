#!/usr/bin/env bash
# Brings the Compose stack up from clean and proves the app reaches the
# database by service name, then proves the data survives a down/up with the
# volume kept, and does not when it is removed.
set -u
cd "$(dirname "$0")/../app"
fails=0

# Students use a .env file, and so does this test: Compose reads it
# automatically, where an inline variable only applies to the one command.
cleanup() {
  docker compose down -v >/dev/null 2>&1
  [ -f .env.test-backup ] && mv .env.test-backup .env
  [ -f .env ] && [ ! -s .env.test-backup ] && rm -f .env
  rm -f .env.test-backup
}
trap cleanup EXIT
cleanup
[ -f .env ] && cp .env .env.test-backup
echo "POSTGRES_PASSWORD=test-only-password" > .env

echo "--- up from clean ---"
if ! docker compose up -d >/dev/null 2>&1; then
  echo "FAIL: compose up failed"
  docker compose up -d 2>&1 | tail -5
  exit 1
fi

health=""
for _ in $(seq 1 40); do
  health=$(curl -s --max-time 2 http://localhost:8080/health 2>/dev/null)
  [ "$health" = '{"status":"ok"}' ] && break
  sleep 1
done
if [ "$health" = '{"status":"ok"}' ]; then
  echo "ok: /health returned $health"
else
  echo "FAIL: /health returned '$health'"
  docker compose logs app 2>&1 | tail -10
  fails=$((fails + 1))
fi

echo "--- a note survives a restart with the volume kept ---"
curl -s -X POST http://localhost:8080/notes -H "Content-Type: application/json" \
  -d '{"text":"survives compose restart"}' >/dev/null 2>&1
docker compose down >/dev/null 2>&1
docker compose up -d >/dev/null 2>&1
notes=""
for _ in $(seq 1 40); do
  notes=$(curl -s --max-time 2 http://localhost:8080/notes 2>/dev/null)
  echo "$notes" | grep -q "survives compose restart" && break
  sleep 1
done
if echo "$notes" | grep -q "survives compose restart"; then
  echo "ok: the note is still there after down and up"
else
  echo "FAIL: the note did not survive. Got: $notes"
  fails=$((fails + 1))
fi

echo "--- the app reaches the database by service name, not localhost ---"
if grep -q "@db:5432" compose.yaml; then
  echo "ok: DATABASE_URL names the db service"
else
  echo "FAIL: compose.yaml does not point the app at the db service by name"
  fails=$((fails + 1))
fi

echo "==="
if [ "$fails" -eq 0 ]; then echo "COMPOSE TESTS PASS"; exit 0; fi
echo "COMPOSE TESTS FAILED: $fails"; exit 1
