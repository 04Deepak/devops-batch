#!/usr/bin/env bash
# Day 7 and 8 tasks: running containers, and building an image worth
# publishing. Unlike the days 1 and 2 paper, this one marks the real Docker
# on your own laptop. You work in your normal terminal; this container only
# looks at what you did.

EXAM_TITLE="DevOps batch: days 7 and 8 (Docker) practical"
TASK_IDS="1 2 3 4 5 6 7 8 9 10"
PASS_MARK=7

WORK="${EXAM_WORK:-/work}"
HOSTNAME_FOR_CURL="${EXAM_HOST:-host.docker.internal}"
NAME="${EXAM_WHO:-student01}"

# --- helpers --------------------------------------------------------------

d() { docker "$@" 2>/dev/null; }

container_running() {
  [ "$(d inspect -f '{{.State.Running}}' "$1")" = "true" ]
}

port_map() {
  d inspect -f \
    '{{range $p, $c := .NetworkSettings.Ports}}{{range $c}}{{$p}}->{{.HostPort}} {{end}}{{end}}' "$1"
}

# docker reports a volume's CreatedAt in local time with an offset
# (2026-12-26T12:52:55+05:30) and a container's Created in UTC
# (2026-12-26T07:22:59.234241971Z). Comparing those as strings is nonsense,
# so both go through date, which is why coreutils is in the image.
epoch_of() {
  date -d "$1" +%s 2>/dev/null
}

# The size has to be the one the candidate reads in docker image ls, not
# the one docker image inspect reports: with the containerd image store
# inspect gives the compressed size, which is roughly a quarter of it, and
# a 738MB image would sail through a 400MB limit.
image_size_mb() {
  local shown
  shown="$(d image ls --format '{{.Size}}' "$1" | head -1)"
  [ -n "$shown" ] || return 1
  echo "$shown" | awk '
    {
      value = $0; sub(/[A-Za-z]+$/, "", value)
      unit  = $0; sub(/^[0-9.]+/, "", unit)
      mult = 1
      if (unit == "B")                   mult = 0.000001
      else if (unit == "kB" || unit == "KB") mult = 0.001
      else if (unit == "MB")             mult = 1
      else if (unit == "GB")             mult = 1000
      else if (unit == "TB")             mult = 1000000
      printf "%d\n", value * mult + 0.5
    }'
}

fetch() {
  curl -fsS --max-time 8 "http://${HOSTNAME_FOR_CURL}:$1$2" 2>/dev/null
}

dockerfile_lines() {
  grep -n "$1" "$WORK/Dockerfile" 2>/dev/null | head -1 | cut -d: -f1
}

# --- Day 7: running containers --------------------------------------------

t1_title="Run nginx and publish it on port 8091"
t1_prompt="Start a container called exam-web from nginx:alpine, in the background, so that port 8091 of your laptop reaches port 80 inside it."
t1_hint="Day 7 part 3. Three flags: one to detach, one to name it, one to map the port. The port flag reads outside:inside."
t1_solution='docker run -d --name exam-web -p 8091:80 nginx:alpine'
t1_check() {
  d inspect exam-web >/dev/null || { echo "there is no container called exam-web"; return 1; }
  container_running exam-web || { echo "exam-web exists but is not running; docker ps -a shows its state"; return 1; }
  case "$(d inspect -f '{{.Config.Image}}' exam-web)" in
    *nginx*) ;;
    *) echo "exam-web is not an nginx image"; return 1 ;;
  esac
  case "$(port_map exam-web)" in
    *"80/tcp->8091"*) return 0 ;;
    *) echo "port 8091 is not mapped to 80; docker ps shows '$(port_map exam-web)'"; return 1 ;;
  esac
}

t2_title="Change its homepage from inside the container"
t2_prompt="Replace nginx's welcome page with one that has your name ($NAME) in it, without rebuilding anything and without restarting the container."
t2_hint="Day 7 part 4. Get a shell inside with exec, then write the file nginx serves."
t2_solution='docker exec -it exam-web sh
echo "<h1>'"$NAME"'</h1>" > /usr/share/nginx/html/index.html
exit'
t2_check() {
  local body
  body="$(fetch 8091 /)" || { echo "nothing answered on port 8091; task 1 has to pass first"; return 1; }
  case "$body" in
    *"$NAME"*) return 0 ;;
    *) echo "the page on 8091 does not mention '$NAME'"; return 1 ;;
  esac
}

t3_title="Run Postgres on a named volume"
t3_prompt="Start a container called exam-db from postgres:16 with a named volume called examdata holding its data directory, /var/lib/postgresql/data."
t3_hint="Day 7 part 6. Postgres refuses to start without a password in an environment variable, and the volume flag is name:path-inside."
t3_solution='docker run -d --name exam-db -e POSTGRES_PASSWORD=dev -v examdata:/var/lib/postgresql/data postgres:16'
t3_check() {
  d inspect exam-db >/dev/null || { echo "there is no container called exam-db"; return 1; }
  container_running exam-db || { echo "exam-db is not running; docker logs exam-db says why"; return 1; }
  d volume inspect examdata >/dev/null || { echo "there is no volume called examdata"; return 1; }
  case "$(d inspect -f '{{range .Mounts}}{{.Type}}:{{.Name}}:{{.Destination}} {{end}}' exam-db)" in
    *"volume:examdata:/var/lib/postgresql/data"*) return 0 ;;
    *) echo "examdata is not mounted at /var/lib/postgresql/data in exam-db"; return 1 ;;
  esac
}

t4_title="Prove the data outlives the container"
t4_prompt="Put a table called things in that database with one row reading 'it survived'. Then destroy exam-db completely, start a new one on the same volume, and leave it running with the row still readable."
t4_hint="Day 7 part 6 again. The marking looks at when the volume was made and when the container was made, so the container has to be the newer of the two."
t4_solution='docker exec -it exam-db psql -U postgres -c "CREATE TABLE things (name TEXT); INSERT INTO things VALUES ('"'"'it survived'"'"');"
docker rm -f exam-db
docker run -d --name exam-db -e POSTGRES_PASSWORD=dev -v examdata:/var/lib/postgresql/data postgres:16'
t4_check() {
  local row vol cnt
  container_running exam-db || { echo "exam-db is not running; task 3 has to pass first"; return 1; }
  row="$(d exec exam-db psql -U postgres -tAc 'SELECT name FROM things' )"
  case "$row" in
    *"it survived"*) ;;
    *) echo "no row reading 'it survived' in a table called things"; return 1 ;;
  esac
  vol="$(epoch_of "$(d volume inspect -f '{{.CreatedAt}}' examdata)")"
  cnt="$(epoch_of "$(d inspect -f '{{.Created}}' exam-db)")"
  [ -n "$vol" ] && [ -n "$cnt" ] || { echo "could not read the creation times"; return 1; }
  if [ "$cnt" -gt "$vol" ]; then
    return 0
  fi
  echo "exam-db is older than the volume, so it is the original container; destroy it and start a new one on examdata"
  return 1
}

# --- Day 8: building an image ---------------------------------------------

t5_title="Write a multi-stage Dockerfile on a small base"
t5_prompt="In your notes-app clone, write a Dockerfile with two build stages that starts from a slim or alpine base image."
t5_hint="Day 8 part 3. Two FROM lines. The first stage installs the dependencies; the second copies only the result."
t5_solution='See day 8 part 3. The shape is: FROM python:3.12-slim AS builder, install into /venv, then a second FROM python:3.12-slim that copies /venv across.'
t5_check() {
  local froms first
  [ -f "$WORK/Dockerfile" ] || { echo "no Dockerfile in $WORK; is your repository mounted?"; return 1; }
  froms="$(grep -c '^[[:space:]]*FROM[[:space:]]' "$WORK/Dockerfile")"
  [ "$froms" -ge 2 ] || { echo "the Dockerfile has $froms FROM line(s); a multi-stage build needs two"; return 1; }
  first="$(grep '^[[:space:]]*FROM[[:space:]]' "$WORK/Dockerfile" | head -1)"
  case "$first" in
    *slim*|*alpine*) return 0 ;;
    *) echo "the first stage starts from '$first', which is the full image; day 8 part 3 wants a smaller base"; return 1 ;;
  esac
}

t6_title="Do not run as root, and order the layers"
t6_prompt="That Dockerfile must switch to a user who is not root, and must copy requirements.txt in before it copies the application code."
t6_hint="Day 8 parts 2 and 3. One USER line, and the order of the two COPY lines is the whole cache lesson."
t6_solution='Add: RUN useradd --create-home --shell /bin/bash notes, then USER notes after the copies. Keep COPY requirements.txt above COPY app.py.'
t6_check() {
  local user req app
  [ -f "$WORK/Dockerfile" ] || { echo "no Dockerfile in $WORK"; return 1; }
  user="$(grep '^[[:space:]]*USER[[:space:]]' "$WORK/Dockerfile" | tail -1 | awk '{print $2}')"
  [ -n "$user" ] || { echo "there is no USER line, so the container runs as root"; return 1; }
  case "$user" in
    root|0) echo "the last USER line is '$user', which is still root"; return 1 ;;
  esac
  grep -q '^[[:space:]]*COPY[[:space:]].*\.[[:space:]]*\.[[:space:]]*$' "$WORK/Dockerfile" \
    && { echo "COPY . . sends the code in before the install, which is the cache mistake from part 2"; return 1; }
  req="$(dockerfile_lines '^[[:space:]]*COPY.*requirements')"
  app="$(dockerfile_lines '^[[:space:]]*COPY.*app\.py')"
  [ -n "$req" ] || { echo "requirements.txt is never copied on its own"; return 1; }
  [ -n "$app" ] || { echo "app.py is never copied"; return 1; }
  [ "$req" -lt "$app" ] || { echo "app.py is copied before requirements.txt, so every code change reinstalls everything"; return 1; }
}

t7_title="Keep what should not ship out of the build"
t7_prompt="Add a .dockerignore next to the Dockerfile that keeps at least .git and .env out of the build context."
t7_hint="Day 8 part 4. It works like .gitignore, one name per line."
t7_solution='Create .dockerignore containing .git, .env, __pycache__/, *.pyc, test_app.py and requirements-dev.txt'
t7_check() {
  local f="$WORK/.dockerignore"
  [ -f "$f" ] || { echo "no .dockerignore in $WORK"; return 1; }
  grep -q '^[[:space:]]*\.git' "$f" || { echo ".dockerignore does not exclude .git"; return 1; }
  grep -q '^[[:space:]]*\.env' "$f" || { echo ".dockerignore does not exclude .env"; return 1; }
}

t8_title="Build it, and keep it under 400MB"
t8_prompt="Build that Dockerfile as exam-notes:v1. The finished image must be smaller than 400MB."
t8_hint="Day 8 part 3 got the same application from 1.68GB to 248MB. docker image ls shows your number."
t8_solution='docker build -t exam-notes:v1 .'
t8_check() {
  local mb
  d image inspect exam-notes:v1 >/dev/null || { echo "there is no image tagged exam-notes:v1"; return 1; }
  mb="$(image_size_mb exam-notes:v1)" || { echo "could not read the size of exam-notes:v1"; return 1; }
  [ "$mb" -lt 400 ] || { echo "exam-notes:v1 is ${mb}MB, which is over the 400MB limit"; return 1; }
}

t9_title="Prove the image really drops root"
t9_prompt="A USER line only counts if it survives the build. The image must report a user id other than 0 when it runs."
t9_hint="Nothing to do here if task 6 is genuinely in the built image. If this fails and task 6 passed, you changed the Dockerfile after you built."
t9_solution='docker run --rm --entrypoint id exam-notes:v1 -u     # must not print 0'
t9_check() {
  local uid
  d image inspect exam-notes:v1 >/dev/null || { echo "there is no image tagged exam-notes:v1"; return 1; }
  uid="$(d run --rm --entrypoint id exam-notes:v1 -u | tr -d '\r\n ')"
  [ -n "$uid" ] || { echo "could not read the user id from the image"; return 1; }
  [ "$uid" != "0" ] || { echo "the image still runs as root (uid 0); rebuild it after adding the USER line"; return 1; }
}

t10_title="Run your own image against the database"
t10_prompt="Run your image as a container called exam-app on port 8093, talking to a Postgres database by container name, so that /health answers {\"status\":\"ok\"}."
t10_hint="Day 8 part 5. Put both containers on one network you create, and point DATABASE_URL at the database's container name, not at localhost."
t10_solution='docker network create exam-net
docker network connect exam-net exam-db
docker run -d --name exam-app --network exam-net -p 8093:8080 -e DATABASE_URL="postgresql://postgres:dev@exam-db:5432/postgres" exam-notes:v1'
t10_check() {
  local body img
  d inspect exam-app >/dev/null || { echo "there is no container called exam-app"; return 1; }
  container_running exam-app || { echo "exam-app is not running; docker logs exam-app says why"; return 1; }
  img="$(d inspect -f '{{.Config.Image}}' exam-app)"
  case "$img" in
    *exam-notes*) ;;
    *) echo "exam-app runs '$img', not your own exam-notes image"; return 1 ;;
  esac
  body="$(fetch 8093 /health)" || { echo "nothing answered on http://localhost:8093/health"; return 1; }
  case "$body" in
    *'"ok"'*) return 0 ;;
    *) echo "/health answered '$body' instead of {\"status\":\"ok\"}"; return 1 ;;
  esac
}
