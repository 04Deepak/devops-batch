# Practicals

Two marked practicals. Both run entirely on the student's own laptop, Mac
or Windows with WSL. No server, no instructor, nothing shared: they build
them, they sit them, they mark themselves.

| Practical | Covers | Tasks | Pass mark |
|---|---|---|---|
| days 1 and 2 | the shell, paths, files, permissions, sudo, apt, processes | 12 | 9 |
| days 7 and 8 | running containers, and building an image worth publishing | 10 | 7 |

## What a student does

Once:

```
git clone https://github.com/04Deepak/devops-batch.git
cd devops-batch
./tests/exam.sh
```

That prints a menu and does the rest. It asks their name the first time and
remembers it, builds whichever image it needs the first time it is used, and
tells them what to do if Docker is not running.

```
  1  Days 1 and 2 (Linux)   sit the test
  2  Days 1 and 2 (Linux)   practice, with hints and answers
  3  Days 7 and 8 (Docker)  show me the tasks
  4  Days 7 and 8 (Docker)  mark my work
  5  Days 7 and 8 (Docker)  practice, with hints and answers
  q  quit
```

Anyone who prefers typing can skip the menu:

```
./tests/exam.sh linux
./tests/exam.sh linux practice
./tests/exam.sh docker
./tests/exam.sh docker check
./tests/exam.sh docker solution 4
```

## How the two differ

**Days 1 and 2** happen inside a throwaway Ubuntu 24.04 container the script
starts for them. They get a shell and five commands: `tasks`, `check`,
`hint N`, `solution N` and `reset`. Nothing they do in there touches their
laptop, and nothing survives the container, so there is nothing they can
break that matters.

**Days 7 and 8** pose nothing inside themselves. The student works in their
own terminal with their own `docker` commands, in their own `notes-app`
clone, exactly as they did on the day. The container only reads what they
left behind: the running containers, the named volume, the Dockerfile on
disk, and the image they built. So they run it twice, once for the tasks
and again for the marking.

## When each can be sat

The days 1 and 2 paper needs Docker, and Docker arrives on day 7. So both
papers are sat from day 7 onwards. The Linux one doubles as revision of the
first week, which is the point of making them sit it after a gap rather
than the same afternoon.

## What they need

- Docker Desktop, installed on day 7 and running.
- On Windows, **everything happens inside WSL**, not PowerShell, and Docker
  Desktop's WSL integration has to be switched on for that distribution.
  Settings, then Resources, then WSL integration.
- Ports 8091 and 8093 free, for the days 7 and 8 paper.
- Network access the first time, to build the images, and for the one task
  that installs a package.

## Marking

Every check reads real state: a file's permission bits, a process table, a
running container's port map, a built image's size as `docker image ls`
prints it. None of them look at shell history, so it does not matter how
they got there, only that they did. Each failure prints one sentence on
what is actually wrong.

`check` can be run as often as they like. With nobody invigilating, these
are papers you work at until they go green, not papers you sit once.

## Two honest limitations

- **The answers are inside the images.** Anyone who goes looking in
  `/opt/exam/tasks.sh` will find every solution string. Nothing here is
  invigilated and nothing is recorded; the only person a student can cheat
  is themselves.
- **The reference solutions are not in the images.** They live in each
  `solutions/` directory and are mounted in only when the practicals
  themselves are verified, so reading an image does not hand over a script
  that does everything.

## Checking that the practicals still work

`tests/verify.sh` builds both images, marks an untouched machine (every task
must fail), then applies the reference solution and marks again (every task
must pass). An exam nobody has ever passed is a guess. It needs ports 8091
and 8093 free and cleans up everything it starts.
