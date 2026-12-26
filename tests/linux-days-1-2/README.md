# Days 1 and 2 practical: Linux

Twelve tasks on the shell, paths, files, permissions, users and processes.
Pass mark 9. Ubuntu 24.04, the same as the machine the first week ran on,
so every command behaves the way it did in class.

It runs on the student's own laptop, in a throwaway container. Nothing is
shared, nothing survives it, and nothing it does touches the laptop itself.

## Sitting it

```
./tests/exam.sh linux
./tests/exam.sh linux practice
```

The first run builds the image, which takes a minute and needs network.

## The five commands inside

| Command | What it does |
|---|---|
| `tasks` | the list, with hints in practice mode |
| `check` | marks the work, a line per task |
| `hint N` | a nudge (practice mode) |
| `solution N` | the answer (practice mode) |
| `reset` | throws the work away and rebuilds the starting world |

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

## Three things to know

- **It needs network access**, because one task is installing a package.
  The apt lists are deliberately absent from the image, so installing
  without refreshing first gives the real `Unable to locate package` error
  from day 2's card.
- **`sudo` here does not ask for a password.** The task is knowing when you
  need `sudo`, not retyping a password.
- **It needs Docker**, which arrives on day 7, so this paper is sat after
  the first week rather than at the end of it. That gap is useful: it makes
  the paper revision as well as a mark.

## Verifying the paper itself

From the repository root, `tests/verify.sh` marks an untouched container
(expects 0/12) and then a solved one (expects 12/12). The reference answer
is in `solutions/solve.sh` and is mounted in for that run only, so it is
never inside the image a student can read.
