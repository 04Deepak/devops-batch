# notes

A very small web application. You did not write it and you will not need to
change it. Over the next two weeks you will put it in a container, have a
robot build it for you, and run it on a cluster. This file is so you know
what it does.

## What it does

It keeps a list of notes in a database. Open it in a browser and you get a
page: a box to write a note, the notes you have written, and the name of the
container serving you. Underneath that page is a small JSON API, which is the
part the rest of the course talks to.

| Ask | What happens |
|---|---|
| `GET /` | The page, as HTML |
| `GET /health` | It answers `{"status":"ok"}` if it is alive |
| `GET /notes` | It gives you every note, as a list |
| `POST /notes` with `{"text":"..."}` | It saves one note |
| `POST /notes/new` with a form | What the page's own Add button does |

The page is plain HTML rendered by the server. No JavaScript, no fonts or
stylesheets fetched from anywhere, so it works on classroom wifi and in a
cluster with no internet access.

"served by" names the machine the page came from. On your laptop that is a
container id. On day 15, with three copies of the application running, it
changes as you refresh, and that is the clearest view you will get of what a
load balancer does.

`/health` exists for machines, not people. On day 13 Kubernetes will call it
every few seconds to decide whether your app is working. That is the only
reason it is there.

## What it needs

Two things, and both come from the environment rather than from this code:

| Variable | What it is | Required |
|---|---|---|
| `DATABASE_URL` | where the database is, as `postgresql://user:password@host:5432/dbname` | yes |
| `PORT` | which port to listen on | no, defaults to 8080 |

Nothing is hardcoded, which is why the same image runs on your laptop and in
a cluster without being rebuilt. That idea is most of day 9.

If you start it without `DATABASE_URL` it tells you so and stops:

```
startup failed: DATABASE_URL is not set. This app needs a Postgres connection string, for example postgresql://notes:secret@localhost:5432/notes
```

That message is deliberate. An application that dies with a readable
sentence costs you a minute; one that dies with forty lines of stack trace
costs you an afternoon.

## Running it

You will do this properly on day 9 with Compose. By hand it needs a Postgres
first:

```bash
docker run -d --name pg -e POSTGRES_PASSWORD=dev -e POSTGRES_USER=notes -e POSTGRES_DB=notes -p 5432:5432 postgres:16
```

Then, with Python and the dependencies installed:

```bash
export DATABASE_URL=postgresql://notes:dev@localhost:5432/notes
python app.py
```

```bash
curl http://localhost:8080/health
```

```
{"status":"ok"}
```

```bash
curl -X POST http://localhost:8080/notes -H "Content-Type: application/json" -d '{"text":"my first note"}'
```

```
{"id":1,"text":"my first note"}
```

```bash
curl http://localhost:8080/notes
```

```
[{"created_at":"2026-12-16T04:39:01.404751+00:00","id":1,"text":"my first note"}]
```

## The files

| File | What it is |
|---|---|
| `app.py` | the whole application, page included |
| `requirements.txt` | what it needs to run |
| `requirements-dev.txt` | what it needs to be tested, which is not the same thing |
| `test_app.py` | seven tests; day 10 makes a robot run them |

The split between the two requirements files matters: the image you ship on
day 8 installs only the first one, because a test runner has no business in
production.
