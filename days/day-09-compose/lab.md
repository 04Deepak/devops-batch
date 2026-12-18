# Day 9 Lab: The application and its database, together

Yesterday you ran two containers by hand, with a network, four environment
variables and two long commands. Today that becomes one file and one
command, and the file goes in git.

Mac users: day 7's `mac.md` still applies, especially the volumes section,
which is what part 4 is about.

```bash
cd ~/notes-app
git switch main
git pull
git switch -c add-compose
```

---

## Part 1: The file

```bash
nano compose.yaml
```

Start with the obvious version, which is wrong in two ways you will find:

```yaml
services:
  db:
    image: postgres:16
    environment:
      POSTGRES_USER: notes
      POSTGRES_PASSWORD: dev
      POSTGRES_DB: notes

  app:
    build: .
    ports:
      - "8080:8080"
    environment:
      DATABASE_URL: postgresql://notes:dev@localhost:5432/notes
    depends_on:
      - db
```

Read it before you run it. Two **services**, which is Compose's word for
containers it manages. `image:` means pull a ready-made one. `build: .`
means build it from the Dockerfile in this directory, which is yesterday's
work being used.

Bring it up:

```bash
docker compose up -d
```

```
[+] Running 3/3
 ✔ Network notes-app_default  Created
 ✔ Container notes-app-db-1   Started
 ✔ Container notes-app-app-1  Started
```

Compose made a network for you, which is the part you did by hand
yesterday. Check:

```bash
docker compose ps
```

The `app` row says `Exited`, not `Up`. Find out why, using day 3's reflex:

```bash
docker compose logs app
```

```
app-1  | psycopg.OperationalError: connection failed: connection to server at "127.0.0.1", port 5432 failed: Connection refused
app-1  | 	Is the server running on that host and accepting TCP/IP connections?
```

**Connection refused.** Day 4's message, for the third time. The card says:
you reached the machine and nothing was listening on that port.

Look at the address in the message: `127.0.0.1`. Day 4 told you what that
means. Inside the app's container, `localhost` is the app's own container,
and there is no database in there. The database is a different container.

---

## Part 2: Containers find each other by service name

Change one word:

```yaml
      DATABASE_URL: postgresql://notes:dev@db:5432/notes
```

`db` is the service's name in this file. Compose puts every service on one
network and makes each name resolve to its container, exactly like the
`/etc/hosts` entries you looked at on day 4.

```bash
docker compose up -d
docker compose ps
```

If `app` is `Up`, try it:

```bash
curl http://localhost:8080/health
```

```
{"status":"ok"}
```

And open it, because today the whole stack came up from one file:

```bash
open http://localhost:8080
```

Same page as yesterday, but yesterday took you four commands and a network
you made by hand. Note the `served by` line: it is a different container id
now, because Compose built and started a new one.

If instead `app` has exited again, read the log:

```bash
docker compose logs app
```

```
app-1  | psycopg.OperationalError: connection failed: connection to server at "172.19.0.2", port 5432 failed: Connection refused
app-1  | 	Is the server running on that host and accepting TCP/IP connections?
```

The same message, with a different address. `172.19.0.2` is the database's
container, so the name worked. Something else is wrong, and it is the next
part. Read these two messages side by side; telling them apart from the
address alone is a skill worth having.

---

## Part 3: `depends_on` is not what you think

`depends_on: [db]` waits for the database container to **start**. It does not
wait for Postgres to be **ready**, and Postgres takes five to fifteen
seconds to initialise a new database.

So the app starts, finds nothing listening yet, and dies. Your container
state says it all:

```bash
docker compose ps -a
```

```
SERVICE   STATUS
app       Exited (1) 3 seconds ago
db        Up 4 seconds
```

The database is fine. The app gave up before it was ready.

Fix it by telling Compose how to ask whether Postgres is ready, and to wait
for the answer:

```yaml
services:
  db:
    image: postgres:16
    environment:
      POSTGRES_USER: notes
      POSTGRES_PASSWORD: dev
      POSTGRES_DB: notes
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U notes"]
      interval: 2s
      timeout: 3s
      retries: 20

  app:
    build: .
    ports:
      - "8080:8080"
    environment:
      DATABASE_URL: postgresql://notes:dev@db:5432/notes
      PORT: 8080
    depends_on:
      db:
        condition: service_healthy
```

A **healthcheck** is a command Compose runs inside the container, over and
over, until it succeeds. `pg_isready` is Postgres's own "are you ready" tool.
`condition: service_healthy` changes `depends_on` from "has started" to "is
working".

```bash
docker compose down
docker compose up -d
```

Watch the order of what it prints:

```
 Container notes-app-db-1   Started
 Container notes-app-db-1   Waiting
 Container notes-app-db-1   Healthy
 Container notes-app-app-1  Started
```

`Waiting`, then `Healthy`, then the app starts. Compose is asking
`pg_isready` over and over until it answers, and holding the app back until
it does. That is the whole fix, visible in four lines.

```bash
docker compose ps
```

```
SERVICE   STATUS
app       Up Less than a second
db        Up 2 seconds (healthy)
```

The `(healthy)` on the database is your healthcheck reporting. Without it
that column just says `Up`, which tells you nothing about whether it works.

```bash
curl http://localhost:8080/health
```

```
{"status":"ok"}
```

Remember this shape. On day 13 Kubernetes asks the same question with a
readiness probe, and the mistake is identical.

---

## Part 4: Data that stays

Add a note:

```bash
curl -X POST http://localhost:8080/notes -H "Content-Type: application/json" -d '{"text":"written on day 9"}'
```

```
{"id":1,"text":"written on day 9"}
```

Now restart everything:

```bash
docker compose down
docker compose up -d
```

Wait a few seconds, then:

```bash
curl http://localhost:8080/notes
```

```
[]
```

Empty. Your note is gone, for the reason you learned on day 7: the
database's files were inside its container, and `down` deleted the
container.

Add a volume, under the `db` service and again at the bottom of the file:

```yaml
    volumes:
      - notesdata:/var/lib/postgresql/data
```

```yaml
volumes:
  notesdata:
```

The bottom block declares the volume; the one inside `db` mounts it. Then:

```bash
docker compose down
docker compose up -d
```

Add a note, `down`, `up`, and read it back:

```bash
curl -X POST http://localhost:8080/notes -H "Content-Type: application/json" -d '{"text":"this one survives"}'
docker compose down
docker compose up -d
curl http://localhost:8080/notes
```

```
[{"created_at":"2026-12-16T05:21:44.112305+00:00","id":1,"text":"this one survives"}]
```

Note what `down` did **not** do: it did not remove the volume. That takes
`down -v`, and it is how you deliberately throw the data away:

```bash
docker compose down -v
docker compose up -d
curl http://localhost:8080/notes
```

```
[]
```

`down` keeps your data. `down -v` destroys it. Know which one you typed.

---

## Part 5: Getting the password out of the file

Your database password is sitting in a file you are about to commit. On day
5 you saw that a committed secret is a leaked secret.

Compose reads a file called `.env` automatically. Make one:

```bash
nano .env
```

```
POSTGRES_PASSWORD=something-only-you-know
```

Then refer to it in `compose.yaml`, in both places:

```yaml
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:?set POSTGRES_PASSWORD in .env}
```

```yaml
      DATABASE_URL: postgresql://notes:${POSTGRES_PASSWORD:?set POSTGRES_PASSWORD in .env}@db:5432/notes
```

The `:?` part means "fail with this message if it is not set", which is much
better than starting with an empty password and finding out later.

```bash
docker compose down -v
docker compose up -d
curl http://localhost:8080/health
```

```
{"status":"ok"}
```

Check that git is not about to betray you:

```bash
git status
```

`.env` must not appear. It is already in `.gitignore` from day 5.

So your password is safe, and the next person to clone this repository has
no idea the file is needed at all. Fix that with the file you do commit:

```bash
nano .env.example
```

```
# Copy this file to .env and change the value. The real .env is in
# .gitignore and must never be committed.
POSTGRES_PASSWORD=change-me-before-you-use-this
```

Same shape, no real secret. This pair, a real file that is ignored next to
an example that is committed, is how nearly every project you will join
handles configuration. Check it is the example and not the real one that git
can see:

```bash
git status --short
```

```
?? .env.example
?? compose.yaml
```

Two untracked files, both of which you want to commit in part 7. `.env` is
not among them, which is the whole point. If it does show up, stop and tell
the instructor.

---

## Part 6: The commands worth knowing

```bash
docker compose up -d
docker compose ps
docker compose logs app
docker compose logs -f app
docker compose down
docker compose down -v
docker compose restart app
docker compose up -d --build
```

The last one matters: `up` alone will reuse the image it built before, so
after changing `app.py` you need `--build` or nothing changes. That is
yesterday's cache lesson, one level up.

---

## Part 7: Commit it

```bash
git add compose.yaml .env.example
git commit -m "Run the app and database together with Compose"
git push -u origin add-compose
```

Open the pull request, get it reviewed, merge, and pull. Check `.env` is not
in the pull request's **Files changed**. If it is, tell the instructor now,
not later.

---

## Stretch task

Run a second copy of the application, on a different port, sharing the same
database.

1. Add a service `app2` that is the same as `app` but published on 8081.
2. Bring it up and confirm both answer: `curl localhost:8080/notes` and
   `curl localhost:8081/notes`.
3. POST a note to 8080 and read it back from 8081.

Then answer: how many databases are running, and how many applications?
That shape, several copies of an application in front of one database, is
exactly what day 12 does with three replicas.

---

## Catch-up block

Missed today? This leaves you where day 10 starts.

```bash
cd ~/notes-app
git switch main
git pull
cp .env.example .env
docker compose up -d
sleep 15
curl http://localhost:8080/health
curl -X POST http://localhost:8080/notes -H "Content-Type: application/json" -d '{"text":"catching up"}'
curl http://localhost:8080/notes
```

You should see `{"status":"ok"}` and then your note. Then read `compose.yaml`
line by line and make sure you can say what each line does, because day 13
rebuilds all of it in a different language.

---

## Reset block

```bash
cd ~/notes-app
docker compose down -v
docker compose up -d --build
sleep 15
curl http://localhost:8080/health
```

```
{"status":"ok"}
```

`down -v` throws away the database contents, which is what you want when the
data is only practice notes. If `up` fails, read `docker compose logs app`
before changing anything.

---

## If you see this error, do this

```
no configuration file provided: not found
```
You are not in the directory with `compose.yaml`. `pwd`, then `cd` to your
repository.

```
psycopg.OperationalError: connection failed: connection to server at "127.0.0.1", port 5432 failed: Connection refused
```
The app is looking inside its own container. Use the service name `db`, not
`localhost`.

```
psycopg.OperationalError: connection failed: connection to server at "172.19.0.2", port 5432 failed: Connection refused
```
The name resolved, so the address is right. Postgres was not ready yet. Add
the healthcheck and `condition: service_healthy` from Part 3.

```
startup failed: DATABASE_URL is not set.
```
The `app` service has no `DATABASE_URL` in its `environment:` block, or there
is a typo in the name.

```
error while interpolating services.db.environment.POSTGRES_PASSWORD: required variable POSTGRES_PASSWORD is missing a value: set POSTGRES_PASSWORD in .env
```
You have not made your `.env` yet. `nano .env` and put a value in
it. This message is the `:?` part of Part 5 doing its job.

```
yaml: line 12: did not find expected key
```
Indentation. YAML cares, and tabs are not spaces. Two spaces per level,
never a tab.

```
Error response from daemon: driver failed programming external connectivity: Bind for 0.0.0.0:8080 failed: port is already allocated
```
Yesterday's container is still running. `docker ps`, then `docker rm -f` the
old one, or `docker compose down` in the directory you started it from.

---

## Homework

1. From a clean start (`docker compose down -v`), bring the stack up and
   time how long until `/health` answers. Write the number down.
2. Remove the healthcheck and `condition: service_healthy`, run
   `docker compose down -v && docker compose up -d`, and write down what
   happens to the `app` service.
3. Put them back, and confirm it works again.
4. Add three notes, run `docker compose down`, bring it up, and confirm all
   three are still there. Then run `docker compose down -v`, bring it up, and
   confirm they are gone.
5. Bring your answers to question 2 and 4 to the next session.

Question 2 is the single most useful thing you will learn this week, because
"it works on my machine and fails on the cluster" is almost always something
starting before the thing it needs.
