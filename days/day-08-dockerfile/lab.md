# Day 8 Lab: Building your own image

Yesterday you ran other people's images. Today you build one from the
application you pushed to GitHub, and publish it so anyone can run it.

Work in your repository, not in a scratch directory. What you write today
gets committed and reviewed like everything else.

Mac users: day 7's `mac.md` still applies, and part 4 is the bit that needs
it.

The application is the one you have had since day 5: the notes API you
copied from `/opt/notes-app`, made into a repository, and pushed to GitHub on
day 6. You are not writing any Python today. You are packaging what is
already there.

Your instinct will be to carry on where day 5 left off:

```bash
cd ~/notes-app
git switch -c add-dockerfile
```

**Do not run that yet.** Days 5 and 6 were on the server; day 7 moved you to
your own laptop, and that is where Docker is. There is no `~/notes-app` here.
Your code is on GitHub, which is exactly what GitHub is for. Clone it, which
is also how you will get code onto any machine for the rest of your life:

```bash
cd ~
git clone git@github.com:YOUR-ORG/notes-app.git
cd notes-app
git switch -c add-dockerfile
```

Replace `YOUR-ORG` with your own GitHub username.

If day 6 did not finish and you have nothing on GitHub of your own, say so
now and clone the course copy instead, which is the same five files:

```bash
cd ~
git clone https://github.com/04Deepak/notes-app.git
cd notes-app
git switch -c add-dockerfile
```

You will be able to build and run today, but not push, because that
repository is not yours. Sort out your own before day 10, which is where
pushing stops being optional.

Then check you have what you expect:

```bash
ls
```

```
README.md  app.py  requirements-dev.txt  requirements.txt  test_app.py
```

Five files, the same five as day 5, because days 5 to 7 added no code. If
you see a `Dockerfile` already, you are in the wrong directory.

---

## Part 1: A first Dockerfile

Create a file called exactly `Dockerfile`, with no extension:

```bash
nano Dockerfile
```

```
FROM python:3.12
WORKDIR /app
COPY . .
RUN pip install -r requirements.txt
CMD ["python", "app.py"]
```

Five instructions, and they are read top to bottom like a recipe:

| Instruction | What it does |
|---|---|
| `FROM` | which image to start from |
| `WORKDIR` | which directory to work in inside the image; creates it if needed |
| `COPY` | copy from your machine into the image |
| `RUN` | run a command while building |
| `CMD` | what to run when a container starts; not during the build |

The difference between `RUN` and `CMD` catches everyone: `RUN` happens once,
while building. `CMD` happens every time a container starts.

Build it:

```bash
docker build -t notes:naive .
```

The `.` at the end is not punctuation. It is the **build context**: the
directory whose contents get sent to Docker. `-t` tags the result with a
name.

Watch the output. Each instruction is a numbered step. Then:

```bash
docker image ls notes
```

```
REPOSITORY   TAG      IMAGE ID       CREATED          SIZE
notes        naive    3c7a9f2b1e4d   10 seconds ago   1.68GB
```

**1.68 gigabytes** to run eighty lines of Python. Remember that number.

---

## Part 2: Why it is so big, and the cache

Two problems, and the build output shows both.

Change one line of the application:

```bash
echo "# a harmless comment" >> app.py
docker build -t notes:naive .
```

Watch which steps say `CACHED` and which run again. The `pip install` runs
again, every time, because `COPY . .` copied `app.py` before the install
step, so changing `app.py` invalidated everything after it.

That is the rule worth memorising: **put the things that rarely change
before the things that change constantly.** Dependencies rarely change. Your
code changes every few minutes.

Undo the comment:

```bash
git checkout app.py
```

---

## Part 3: A Dockerfile that is not embarrassing

Replace the whole file:

```bash
nano Dockerfile
```

```
# Two stages. The first installs the dependencies; the second copies only
# the result, so the finished image carries no build tools and no pip cache.
FROM python:3.12-slim AS builder

WORKDIR /app

# Dependencies are copied on their own, before the application code, so that
# editing app.py does not invalidate this layer and reinstall everything.
COPY requirements.txt .
RUN python -m venv /venv && /venv/bin/pip install --no-cache-dir -r requirements.txt


FROM python:3.12-slim

# A container that does not need to be root should not be root.
RUN useradd --create-home --shell /bin/bash notes

WORKDIR /app
COPY --from=builder /venv /venv
COPY app.py .

USER notes
ENV PATH="/venv/bin:$PATH"
ENV PORT=8080
EXPOSE 8080

CMD ["python", "app.py"]
```

Four changes, each worth a sentence:

- **`python:3.12-slim` instead of `python:3.12`.** The full image carries a
  compiler toolchain and documentation you will never use.
- **Two `FROM` lines.** Everything the first stage builds is thrown away
  except what the second stage explicitly copies. That is what
  `COPY --from=builder` does.
- **`COPY requirements.txt` before `COPY app.py`.** Part 2's lesson, applied.
- **`USER notes`.** Everything after this line runs as an ordinary user, not
  as root. Day 2's lesson, inside a container.

`EXPOSE` is documentation only; it does not publish anything. `-p` still
does that, as yesterday.

Build and compare:

```bash
docker build -t notes:v1 .
docker image ls notes
```

```
REPOSITORY   TAG      IMAGE ID       CREATED          SIZE
notes        v1       9f1c4a7b2e8d   5 seconds ago    248MB
notes        naive    3c7a9f2b1e4d   8 minutes ago    1.68GB
```

**1.68GB to 248MB**, same application. Nothing was removed that the program
needs.

Now prove the cache behaves:

```bash
echo "# a harmless comment" >> app.py
docker build -t notes:v1 .
```

```
 => CACHED [builder 4/4] RUN python -m venv /venv && /venv/bin/pip install ...
```

`CACHED` on the install step, this time. The rebuild takes about a second
instead of a minute.

```bash
git checkout app.py
```

---

## Part 4: Not sending what you should not send

`COPY . .` sends everything in the directory, including `.git`, including a
`.env` if you ever make one. Stop that with a `.dockerignore`:

```bash
nano .dockerignore
```

```
# Anything listed here is never sent to the build, which keeps the image
# small and stops a local .env from ever reaching a published image.
.git
.gitignore
__pycache__/
*.pyc
.pytest_cache/
.env
.DS_Store
test_app.py
requirements-dev.txt
README.md
```

It works like `.gitignore`, for builds. Note what is excluded and why: the
tests and the development requirements have no business in a production
image, which is the reason day 5 gave you two requirements files. `.DS_Store`
is a file macOS leaves in every folder you have opened in Finder; Windows
users will never see one and can leave the line in anyway.

Rebuild and confirm nothing broke:

```bash
docker build -t notes:v1 .
```

---

## Part 5: Run your own image

It needs a database, like yesterday. Put both on one network so they can
find each other by name:

```bash
docker network create notes-net
docker run -d --name db --network notes-net -e POSTGRES_PASSWORD=dev -e POSTGRES_USER=notes -e POSTGRES_DB=notes postgres:16
```

Wait about fifteen seconds; Postgres is slow to be ready, as you saw
yesterday. Then:

```bash
docker run -d --name app --network notes-net -p 8080:8080 -e DATABASE_URL="postgresql://notes:dev@db:5432/notes" notes:v1
```

```bash
curl http://localhost:8080/health
```

```
{"status":"ok"}
```

Now stop reading the terminal and open it:

```bash
open http://localhost:8080
```

On Windows use `start http://localhost:8080`, or just type `localhost:8080`
into your browser.

That is your own application, in your own image, built by you. Write a note
in the box and press Add.

Look at the small grey line under the heading:

```
served by 7a7ad5d447e3
```

That is the container id of the thing answering you, the same id
`docker ps` shows. Nothing else on your laptop is serving that page. Keep
that line in mind: on day 15 you will run three copies of this application at
once, and refreshing the page will land you on different ones.

```bash
curl -X POST http://localhost:8080/notes -H "Content-Type: application/json" -d '{"text":"from my own image"}'
```

```
{"id":1,"text":"from my own image"}
```

```bash
curl http://localhost:8080/notes
```

The note you typed into the page and the note you posted with `curl` are both
there, in both places. The page and the API are two doors into one
application, which is worth knowing before day 13 asks a machine to use the
second one.

Look closely at the `DATABASE_URL` you passed: the host is `db`, the
container's name. Day 4's names, inside Docker's own network. Tomorrow
Compose does this part for you.

---

## Part 6: Publishing to GitHub Container Registry

An image on your laptop is no use to a cluster. Publish it.

You need a token first, because your password will not work. On GitHub:
**Settings**, **Developer settings**, **Personal access tokens**,
**Tokens (classic)**, **Generate new token (classic)**. Tick exactly
`write:packages` (which selects `read:packages` too), generate it, and copy
it. It is shown once.

```bash
export CR_PAT=paste-your-token-here
echo $CR_PAT | docker login ghcr.io -u YOUR-GITHUB-USERNAME --password-stdin
```

```
Login Succeeded
```

Registry names are part of the image name, so tag it with the full address:

```bash
docker tag notes:v1 ghcr.io/YOUR-ORG/notes-app:v1
docker image ls | grep notes-app
```

**Type your username in lowercase**, whatever capitals it has on GitHub.
Registries do not allow them. If your GitHub name is `04Deepak`, the image
is `ghcr.io/04deepak/notes-app`. Log in with your name as it really is, tag
with it lowercased, and both work: the login is a username, the tag is an
image name, and only one of them has the rule.

```bash
docker push ghcr.io/YOUR-ORG/notes-app:v1
```

```
The push refers to repository [ghcr.io/YOUR-ORG/notes-app]
9f1c4a7b2e8d: Pushed
a7b2e8d9f1c4: Pushed
v1: digest: sha256:4d7a... size: 1374
```

On GitHub, your organisation's **Packages** tab now lists `notes-app`. By
default it is private; open it, **Package settings**, and change visibility
to **public**, so day 12's cluster can pull it without credentials.

Tagging is a name, not a copy. `notes:v1` and `ghcr.io/YOUR-ORG/notes-app:v1`
are two names for one image, which is why the push had nothing to build.

---

## Part 7: Commit it

```bash
git add Dockerfile .dockerignore
git commit -m "Add a multi-stage Dockerfile"
git push -u origin add-dockerfile
```

Open the pull request, have a neighbour review it, and merge it. Then:

```bash
git switch main
git pull
```

Day 6's loop, with real work in it.

---

## Stretch task

Make the image smaller than 248MB, and report the before and after.

Things worth trying, in order of how much they gain:

1. A smaller base: `python:3.12-alpine` instead of `-slim`. Be warned,
   `psycopg` may need build packages on Alpine, which is itself a lesson.
2. Remove anything in the final stage that only the builder needed.
3. Check what `.dockerignore` is still letting through:
   `docker build --no-cache --progress=plain . 2>&1 | grep transferring`

Report your number. Smallest image in the room wins nothing, which is the
correct prize.

---

## Catch-up block

Missed today? This leaves you where day 9 starts: a working image built from
your own repository.

```bash
cd ~/notes-app
git switch main
git pull
docker build -t notes:v1 .
docker network create notes-net 2>/dev/null
docker rm -f db app 2>/dev/null
docker run -d --name db --network notes-net -e POSTGRES_PASSWORD=dev -e POSTGRES_USER=notes -e POSTGRES_DB=notes postgres:16
sleep 15
docker run -d --name app --network notes-net -p 8080:8080 -e DATABASE_URL="postgresql://notes:dev@db:5432/notes" notes:v1
curl http://localhost:8080/health
```

```
{"status":"ok"}
```

If your `main` does not have a `Dockerfile` yet, copy the one from Part 3 by
hand. Typing it is the lesson.

---

## Reset block

```bash
docker rm -f app db 2>/dev/null
docker network rm notes-net 2>/dev/null
docker image rm notes:naive notes:v1 2>/dev/null
docker build -t notes:v1 ~/notes-app
```

Rebuilding from scratch costs about a minute. Do not prune everything; you
still need yesterday's base images.

---

## If you see this error, do this

```
ERROR: failed to build: failed to solve: failed to read dockerfile: open Dockerfile: no such file or directory
```
You are not in the directory with the Dockerfile, or you named it
`dockerfile.txt`. `ls` and check. The name is `Dockerfile`, capital D, no
extension.

```
ERROR: failed to build: failed to solve: failed to compute cache key: failed to calculate checksum of ref ...: "/requirements.txt": not found
```
`COPY` cannot find that file in the build context. Either it is not there, or
your `.dockerignore` is excluding it. The build context is the directory you
passed as the last argument to `docker build`. Ignore the long reference in
the middle of the message; the filename at the end is the information.

```
unauthorized: unauthenticated: User cannot be authenticated with the token provided.
```
Your `docker login ghcr.io` did not work, or the token lacks
`write:packages`. Generate a new token with that box ticked.

```
denied: permission_denied: write_package
```
You are logged in, but not allowed to publish to that organisation. Check
the organisation name in the tag matches one you belong to.

```
error parsing reference: "ghcr.io/04Deepak/notes-app:v1" is not a valid repository/tag: invalid reference format: repository name (04Deepak/notes-app) must be lowercase
```
There is a capital letter in your image name. The last four words are the
whole message; everything before them is Docker showing its working. Lowercase
the username part of the tag and run it again. Your GitHub account keeps its
capitals; only the image name loses them.

**The build fails on `COPY app.py .` even though the file is right there.**
Check `.dockerignore`. Verified: if `app.py` is listed there, the build fails
with the same "not found" message above, because an ignored file is not in
the build context at all. A `.dockerignore` that is too greedy looks exactly
like a missing file.

```
exec /venv/bin/python: no such file or directory
```
The second stage is missing something the first stage built. Check your
`COPY --from=builder` line.

---

## Homework

1. Build the multi-stage image and record its exact size from
   `docker image ls`.
2. Change one line in `app.py`, rebuild, and count how many steps say
   `CACHED`. Then move `COPY app.py .` to just after `WORKDIR`, rebuild
   twice, and count again. Write down the difference.
3. Push your image to `ghcr.io/YOUR-ORG/notes-app:v1` and make the package
   public.
4. Run your own published image on a clean container with a fresh Postgres,
   and show `/health` returning ok.
5. Bring your answer to question 2 to the next session.

Question 2 is the whole of Part 2, done with your own hands. The difference
between a one-second rebuild and a one-minute rebuild is layer order, and
you will care about that every working day.
