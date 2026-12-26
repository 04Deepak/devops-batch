# Practicals

Two marked practicals, each a Docker image, each with a practice mode and a
test mode.

| Practical | Covers | Sat | Runs on | Tasks | Pass mark |
|---|---|---|---|---|---|
| `linux-days-1-2` | days 1 and 2 | end of day 2, or any time after | the server | 12 | 9 |
| `docker-days-7-8` | days 7 and 8 | end of day 8 | the candidate's own laptop | 10 | 7 |

They are split because the days are. Days 1 and 2 are Linux on the shared
server, where nobody has Docker of their own yet, so that paper runs inside
a throwaway Ubuntu container the instructor starts for them. Days 7 and 8
are Docker on their own laptops, so that paper does not pose tasks of its
own at all: it marks the real containers, volumes and images their own
commands left behind.

## The two modes

Every image takes `EXAM_MODE`:

- `practice` prints a hint under each task and will tell you the answer with
  `solution N`. Nothing is recorded. This is the revision mode.
- `test` is the default. Same tasks, no hints shown up front, and `solution`
  refuses to answer.

In both modes `check` marks the work and prints a score, a line per task,
and one sentence on what is wrong with each failure.

## Marking

Every check reads real state: a file's permission bits, a process table, a
running container's port map, a built image's size. None of them look at
shell history, so it does not matter how a candidate got there, only that
they did. A task that depends on an earlier one says so in its failure line
rather than failing silently.

## Two honest limitations

- **The answers are inside the images.** A candidate with `sudo` on the
  days 1-2 container can read `/opt/exam/tasks.sh` and find every solution
  string, and `sudo` is needed for two of the tasks. This is a classroom
  paper, not an invigilated exam; if that matters, watch the room.
- **The reference solutions are not in the images.** They live in each
  `solutions/` directory and are mounted in only when the practicals
  themselves are verified, so that reading the image does not hand over a
  script that does everything.

## Checking that the practicals still work

`verify.sh` builds both images, marks an untouched machine (every task must
fail), then applies the reference solution and marks again (every task must
pass). An exam nobody has ever passed is a guess.

```
tests/verify.sh
```

It needs Docker, network access, and host ports 8091 and 8093 free. It
cleans up everything it starts.
