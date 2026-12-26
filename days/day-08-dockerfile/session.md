# Day 8 Session: Dockerfile, layers and the registry

**Student handout:** `lab.md` in this directory.

The number that carries this session is **1.68GB to 248MB**, same
application. Verified, both builds, on the real app. Put both numbers on the
board and do not give away the second one until Part 3.

---

## Before the room arrives

- [ ] A **personal access token** is needed for Part 6, and students cannot
      push to GHCR without one. Decide whether you walk them through
      creating it or hand out a prepared screenshot. Classic token, scope
      `write:packages`.
- [ ] **Walk Part 6 yourself today.** The GHCR login, push and package
      visibility steps were not verified in rehearsal, because that means
      publishing to a real account. Everything up to and including Part 5
      was verified end to end; Part 6 was not. Do it once before class.
- [ ] Decide whether packages are published under the organisation or each
      student's own account, and say which in Part 6's tag. Day 12 pulls
      from whatever you choose.
- [ ] Students clone their repository to their laptop at the top of the lab.
      Their day 3 SSH key is on the server, not on their laptop. Either they
      make a second key and add it to GitHub, or they clone over HTTPS
      today. **Decide this before class**; it is the first five minutes of
      the lab and it will stop the room dead.

---

## 15 min: Recap

Homework was the nginx change that vanished and the Postgres volume that
survived. Ask for the one-sentence answer to question 3. You want to hear
that the filesystem went with the container.

Then today's frame: yesterday they ran other people's images, and the
application they pushed on day 6 is still not in one. Today it is.

---

## 45 min: Concept and live demo

Write the five instructions on the board as you use them, not before:
`FROM`, `WORKDIR`, `COPY`, `RUN`, `CMD`.

Make the `RUN` versus `CMD` distinction explicit and early, because it
confuses everyone: `RUN` happens once, while building. `CMD` happens every
time a container starts.

Build the naive version live:

```bash
docker build -t notes:naive .
docker image ls notes
```

```
REPOSITORY   TAG      TAG       SIZE
notes        naive              1.68GB
```

Stop on that number. Ask the room how big they expected eighty lines of
Python to be. Let someone guess.

Then demonstrate the cache, which is the part they will feel every day:

```bash
echo "# a harmless comment" >> app.py
docker build -t notes:naive .
```

Point at the `pip install` step running again. Ask why. Lead them to it:
`COPY . .` copied the changed file before the install, so everything after
it was invalidated.

**Put what rarely changes before what changes constantly.** Write that on
the board.

Do not type the multi-stage Dockerfile out in full; they do that in the lab.
Explain the two ideas instead:

- Two `FROM` lines means the first stage's mess is thrown away, and only
  what you explicitly copy survives.
- `USER notes` means the container stops being root, which is day 2's
  lesson arriving inside an image.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 7.

Pace markers:

- 10 min in, everyone has their repository cloned to their laptop. Watch
  this; see the pre-class note about SSH keys.
- 25 min in, the naive image built, with the 1.68GB on their own screen.
- 45 min in, the multi-stage image built and the comparison seen.
- 60 min in, Part 5 running, their own image serving `/health`.
- Part 6 and 7 may run into the clinic. That is acceptable; the publish is
  less important than the build.

Watch for:

- A file called `Dockerfile.txt`, courtesy of a text editor. The build error
  names the file it cannot find.
- Students building from the wrong directory and blaming the Dockerfile.
- Anyone who pastes their token into a chat or a shared document. Say
  something about that before Part 6, not after.
- Forgetting to wait for Postgres in Part 5. Fifteen seconds.
- `docker build` with no `.` at the end. The error is unhelpful; the fix is
  one character.

Fast third: the stretch task, making it smaller than 248MB. The Alpine
attempt failing on `psycopg` build dependencies is a better lesson than it
succeeding, so let them try.

---

## 25 min: Breakage clinic

### Breakage 1: COPY cannot find a file that is right there

```bash
docker build -t broken .
```

```
ERROR: failed to build: failed to solve: failed to compute cache key: failed to calculate checksum of ref ...: "/requirements.txt": not found
```

Two causes, and they look identical:

1. You are building from a directory that does not contain the file. The
   build context is whatever you passed as the last argument.
2. Your `.dockerignore` excludes it. Verified: an ignored file is not in the
   build context at all, so `COPY` reports it as missing even while `ls`
   shows it to you.

Demonstrate the second one, because it is the surprising one: add `app.py`
to `.dockerignore`, build, and watch it fail on a file the room can see.

Teach the reading habit: that message has a long machine reference in the
middle. The filename at the end is the only part that matters.

### Breakage 2: my change is not in the image

```bash
echo "# changed" >> app.py
docker build -t notes:v1 .
```

With `COPY app.py` late in the file, the install step says `CACHED` and the
build takes a second. Then move `COPY app.py .` to just after `WORKDIR`,
make another change, and build twice.

Have the room count `CACHED` lines both ways. The difference between a
one-second rebuild and a one-minute rebuild is layer order and nothing else.

Then say the related trap out loud, since they will hit it alone: if you
change a file and the image does not change, you almost certainly built a
different directory, or you forgot to rebuild at all. `docker image ls` and
the `CREATED` column settle it.

### Breakage 3: the image nobody can pull

Show the published package on GitHub while its visibility is still
**private**, then try to pull it from a machine that is not logged in:

```bash
docker pull ghcr.io/YOUR-ORG/notes-app:v1
```

It fails. The image is fine; the permission is not.

This matters more than it looks: on day 12 Kubernetes pulls this image, and
a private package with no credentials configured is `ImagePullBackOff`,
which is the single most common first failure in a cluster. Set the package
to public now and they will not meet it. Leave it private and they will.

---

## 20 min: Homework brief and questions

Homework is the size, the cache experiment, the publish, and running their
own published image. Question 2, counting `CACHED` lines with the `COPY`
line in two positions, is the one to insist on.

Point forward: tomorrow they stop typing `docker run` with six flags.
Everything they did in Part 5 by hand becomes four lines of a file, and the
application and its database come up together with one command.

---

## The two practicals

Both papers can be sat from today, on their own laptops, start to finish,
with no server and nobody marking but themselves. Point them at
`tests/README.md`: clone the course repository and run `tests/exam.sh`.

The days 7 and 8 paper is ten tasks against their own containers and
images, pass mark 7. It poses nothing itself: they work in their own
terminal as usual and it reads what they left behind, so they run it once
for the tasks and again for the marking. Today is the day to sit it, while
their image still exists.

The days 1 and 2 paper is the twelve Linux tasks they were promised in week
one. Now that Docker exists on their laptop they can finally run it.

Two things to say out loud. It needs ports 8091 and 8093 free, which is the
Mac card's AirPlay problem wearing different numbers. And it mounts the
Docker socket, which gives it control of their Docker; the image is forty
lines of shell and they are welcome to read it.
