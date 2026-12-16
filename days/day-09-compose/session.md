# Day 9 Session: Compose, the app and its database together

**Student handout:** `lab.md` in this directory.

> **This is the second compressible day.** If the batch is behind by day 11,
> cut the 25 minutes of Part 4's volume deep-dive and the stretch task.
> Keep Part 2 (service-name discovery) and Part 3 (readiness) at all costs:
> day 13 rebuilds both in Kubernetes and the mistakes are identical.

The spine of today is one sentence, and it is worth saying three times:
**the same error message means two different things depending on the address
in it.**

---

## Before the room arrives

- [ ] Students need yesterday's image to build, so their `Dockerfile` must
      be merged into `main`. Anyone whose pull request is still open will
      fail at `build: .`.
- [ ] **Tell them to use a `.env` file, never an inline variable.** Verified
      the hard way: `POSTGRES_PASSWORD=dev docker compose up -d` works, and
      then every following `docker compose ps` or `logs` fails with an
      interpolation error, because the variable only applied to the one
      command. A student who does this will think Compose is broken.
- [ ] Postgres takes five to fifteen seconds to initialise a fresh database.
      The whole of Part 3 depends on that being true, so do not pre-warm
      anything.

---

## 15 min: Recap

Homework was the image size, the `CACHED` count with `COPY app.py` in two
positions, and the publish. Ask for the two cache numbers. You want to hear
"about a minute" against "about a second".

Then today's frame: yesterday took two long commands, a network created by
hand, and four flags they had to remember. Ask what happens when they hand
that to someone else. The answer is a file.

---

## 45 min: Concept and live demo

Keep this slot short and spend the time on the two failures; they are the
session.

Write the first version of `compose.yaml` on screen, the one with
`localhost` in it, and bring it up:

```bash
docker compose up -d
docker compose ps
```

The `app` row says `Exited`. Ask the room what to do next and wait for
someone to say the logs. Then:

```bash
docker compose logs app
```

```
app-1  | psycopg.OperationalError: connection failed: connection to server at "127.0.0.1", port 5432 failed: Connection refused
```

Hold the day 4 card up. Ask which question this is. Then point at the
address: `127.0.0.1`. Inside the app's container, `localhost` is the app
itself, and there is no database in there.

Change `localhost` to `db` and bring it up again. Now, on a clean volume,
it usually fails **again**, with the same message and a different address:

```
app-1  | psycopg.OperationalError: connection failed: connection to server at "172.19.0.2", port 5432 failed: Connection refused
```

This is the moment of the day. Same error, different cause. The name
resolved, so networking is fine; Postgres simply was not ready. Show:

```bash
docker compose ps -a
```

```
SERVICE   STATUS
app       Exited (1) 3 seconds ago
db        Up 4 seconds
```

Then explain `depends_on` honestly: it waits for the container to start, not
for the program inside it to work. Add the healthcheck live and show the
output change:

```
 Container notes-app-db-1   Waiting
 Container notes-app-db-1   Healthy
 Container notes-app-app-1  Started
```

Say the forward reference plainly, because it is the reason this day exists:
**day 13 asks the same question with a readiness probe, and students who
understand it here will debug it there in two minutes instead of an hour.**

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 7.

Pace markers:

- 15 min in, first `up` done and the `localhost` failure seen.
- 35 min in, through Part 3, with `Waiting` and `Healthy` on their screen.
- 55 min in, through Part 4, having lost data and then kept it.
- Part 5 to 7 in the remainder.

Watch for:

- YAML indentation. It is the first time this course has cared, and it will
  eat ten minutes. Two spaces, never a tab. Tell them before they start.
- Students who fix the `localhost` problem and the readiness problem in one
  edit, and so never see the second message. Make them do Part 3 as
  written; the two failures are the point.
- `docker compose up -d` without `--build` after changing `app.py`, then
  concluding nothing works.
- Anyone about to commit `.env`. Check **Files changed** on the pull
  requests yourself in Part 7.
- `down` versus `down -v`. Someone will destroy data they wanted and someone
  else will keep data they thought they had deleted.

Fast third: the stretch task, two app services on one database, which is the
shape of day 12's three replicas.

---

## 25 min: Breakage clinic

The lab already contains all three failures; the clinic is where you make
them diagnosable rather than just fixed.

### Breakage 1: the same message, two causes

Put both log lines on the projector, one above the other:

```
connection to server at "127.0.0.1", port 5432 failed: Connection refused
connection to server at "172.19.0.2", port 5432 failed: Connection refused
```

Cover the addresses and ask the room to tell them apart. They cannot. Then
uncover them.

- `127.0.0.1`: the app is talking to itself. The hostname is wrong. Use the
  service name.
- A container address like `172.19.0.2`: the name resolved correctly, so the
  wiring is right and something else is wrong, which is almost always that
  the database is not ready yet.

Make them write that in the margin of the day 4 card. It is the fastest
diagnosis in the course and almost nobody is taught it.

### Breakage 2: depends_on that does not wait

Delete the healthcheck live, then:

```bash
docker compose down -v
docker compose up -d
docker compose ps -a
```

```
app       Exited (1) 3 seconds ago
db        Up 4 seconds
```

Ask the awkward question: whose fault is this? Not the database's, it is
running. Not really the app's either, it asked at a reasonable moment. It is
the ordering that is wrong, and `depends_on` on its own does not express
what people assume it does.

Then put it back and show `Waiting` and `Healthy` again. Say that a
production system restarts things in an order nobody chose, which is why an
application that survives being started too early is worth more than one that
has to be started in the right order.

### Breakage 3: the variable that is not there

```bash
docker compose ps
```

```
error while interpolating services.db.environment.POSTGRES_PASSWORD: required variable POSTGRES_PASSWORD is missing a value: set POSTGRES_PASSWORD in .env
```

Two things to show here.

First, that the message is deliberate: the `:?` in `compose.yaml` wrote it.
Compare with the alternative, a database that starts with an empty password
and a problem discovered much later. A loud failure at startup is a feature.

Second, the trap that is worth more than the lesson: if they ran
`POSTGRES_PASSWORD=dev docker compose up -d`, the stack comes up and then
every following command fails with this error, because the variable existed
for one command only. Verified. A `.env` file is read by every Compose
command, which is why the lab uses one.

Close by connecting it to day 11: `.env` is for their laptop, and on day 11
the same value lives in GitHub's repository secrets instead, because a robot
cannot read a file that is correctly not in git.

---

## 20 min: Homework brief and questions

Homework is the startup timing, removing the healthcheck to watch it break,
and the `down` versus `down -v` pair. Question 2 is the one to insist on;
say out loud that "works on my machine, fails on the cluster" is almost
always something starting before the thing it needs.

Point forward: tomorrow nobody runs the tests by hand again. A robot runs
them on every push, and tells them when they have broken something before
anyone else notices.
