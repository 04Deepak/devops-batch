#!/usr/bin/env bash
# The reference answer to all ten tasks, run on the laptop the way a
# candidate would run them. It exists so the exam itself can be verified:
# an exam nobody has ever passed is not an exam, it is a guess.
#
#   solve.sh <work-dir> <dir holding the five notes-app files>
#
# It is not baked into the image.
set -euo pipefail

WORK="${1:?usage: solve.sh <work-dir> <notes-app source dir>}"
SRC="${2:?usage: solve.sh <work-dir> <notes-app source dir>}"

echo "== cleaning up anything left from a previous run"
docker rm -f exam-web exam-db exam-app >/dev/null 2>&1 || true
docker network rm exam-net >/dev/null 2>&1 || true
docker volume rm examdata >/dev/null 2>&1 || true

echo "== task 1: nginx on 8091"
docker run -d --name exam-web -p 8091:80 nginx:alpine >/dev/null

echo "== task 2: the page says who I am"
WHO="${STUDENT:-student01}"
docker exec exam-web sh -c "echo '<h1>$WHO</h1>' > /usr/share/nginx/html/index.html"

echo "== task 3: postgres on a named volume"
docker run -d --name exam-db -e POSTGRES_PASSWORD=dev \
  -v examdata:/var/lib/postgresql/data postgres:16 >/dev/null

echo "== waiting for postgres"
for _ in $(seq 1 60); do
  if docker exec exam-db pg_isready -U postgres >/dev/null 2>&1; then break; fi
  sleep 1
done

echo "== task 4: write a row, destroy the container, come back to it"
docker exec exam-db psql -U postgres -c \
  "CREATE TABLE things (name TEXT); INSERT INTO things VALUES ('it survived');" >/dev/null
sleep 2
docker rm -f exam-db >/dev/null
docker run -d --name exam-db -e POSTGRES_PASSWORD=dev \
  -v examdata:/var/lib/postgresql/data postgres:16 >/dev/null
for _ in $(seq 1 60); do
  if docker exec exam-db pg_isready -U postgres >/dev/null 2>&1; then break; fi
  sleep 1
done

echo "== tasks 5 to 7: the repository, the Dockerfile and the .dockerignore"
mkdir -p "$WORK"
for f in README.md app.py requirements.txt requirements-dev.txt test_app.py; do
  cp "$SRC/$f" "$WORK/$f"
done
cp "$SRC/Dockerfile" "$WORK/Dockerfile"
cp "$SRC/.dockerignore" "$WORK/.dockerignore"

echo "== task 8: build it"
docker build -q -t exam-notes:v1 "$WORK" >/dev/null

echo "== task 10: run it against the database"
docker network create exam-net >/dev/null
docker network connect exam-net exam-db
docker run -d --name exam-app --network exam-net -p 8093:8080 \
  -e DATABASE_URL="postgresql://postgres:dev@exam-db:5432/postgres" \
  exam-notes:v1 >/dev/null

for _ in $(seq 1 30); do
  if curl -fsS --max-time 2 http://localhost:8093/health >/dev/null 2>&1; then break; fi
  sleep 1
done

echo "== solved; work dir is $WORK"
