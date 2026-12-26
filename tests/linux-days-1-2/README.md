# Days 1 and 2 practical: Linux

Twelve tasks on the shell, paths, files, permissions, users and processes.
Pass mark 9. Ubuntu 24.04, the same as the server the course runs on, so
every command they were taught behaves the way it did in class.

Each candidate gets their own throwaway container. Nothing is shared and
nothing survives it, so there is nothing they can break that matters.

## Build it on the server

```
docker build -t devops-linux-test tests/linux-days-1-2
```

## Let candidates start their own

They have SSH accounts, not Docker. Giving them Docker would give them root
on the host, so install a wrapper that starts one container and nothing
else:

```
sudo cp tests/linux-days-1-2/sit-exam /usr/local/bin/sit-exam
sudo chmod 755 /usr/local/bin/sit-exam
echo "%students ALL=(root) NOPASSWD: /usr/local/bin/sit-exam" | sudo tee /etc/sudoers.d/90-sit-exam
sudo chmod 440 /etc/sudoers.d/90-sit-exam
```

Then each candidate, in their own SSH session, runs one of:

```
sudo sit-exam
sudo sit-exam practice
```

The wrapper passes their own username through, so the paper is marked in
their name, and names the container `exam-<username>` so you can see the
room in `docker ps`.

## Or start one yourself

```
docker run --rm -it -e STUDENT=priya devops-linux-test
docker run --rm -it -e STUDENT=priya -e EXAM_MODE=practice devops-linux-test
```

## What the candidate sees

A shell, and five commands:

| Command | What it does |
|---|---|
| `tasks` | the list, with hints in practice mode |
| `check` | marks the work, a line per task |
| `hint N` | a nudge (practice mode) |
| `solution N` | the answer (practice mode) |
| `reset` | throws their work away and rebuilds the starting world |

## What it covers

Day 1: making a directory, writing a file with `echo` and `>`, copy and
rename, deleting exactly one file, adding a line with `>>` or nano, and
building a path three levels deep.

Day 2: `chmod 600` and `chmod 644`, writing an executable script and running
it, taking back a file root owns with `sudo chown`, installing a package
with `apt`, and finding a running process and killing it.

The container starts with a `sleep 9999` already running, an `inbox` with
files to copy and delete, a `public.txt` locked to 600, and a
`locked/root-owned.txt` that belongs to root. The last one is the only task
that genuinely needs `sudo`.

## Two things to know

- **It needs network access**, because one task is installing a package.
  The apt lists are deliberately absent from the image, so a candidate who
  installs without refreshing first gets the real `Unable to locate package`
  error from day 2's card.
- **`sudo` here does not ask for a password**, unlike the server. The task
  is knowing when you need `sudo`, not retyping a password.

## Verifying the paper itself

From the repository root, `tests/verify.sh` marks an untouched container
(expects 0/12) and then a solved one (expects 12/12). The reference answer
is in `solutions/solve.sh` and is mounted in for that run only, so it is
never inside the image a candidate can read.
