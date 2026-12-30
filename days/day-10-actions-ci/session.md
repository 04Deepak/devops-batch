# Day 10 Session: Continuous integration

**Student handout:** `lab.md` in this directory.

Today's whole value is the red tick. A green tick they have never seen go
red teaches nothing, so Part 4 is not optional and the clinic repeats it.

---

## Before the room arrives

- [ ] Repositories must be **public**, or Actions minutes are capped. Check
      one student's repository settings.
- [ ] Their `main` needs `compose.yaml` and `test_app.py` merged, from day 9
      and day 5.
- [ ] **The workflow was validated with `actionlint` and its commands were
      run for real against a Postgres container.** What was not verified is
      GitHub's own execution of it, because that needs a push to a real
      repository. Push it to one repository of yours before class and watch
      it go green, so the room's first run is not your first run either.
- [ ] Know roughly how long a run takes on your repository, so you can tell
      whether a student's three-minute wait is normal or stuck.

---

## 15 min: Recap

Homework was the startup timing and what happens when the healthcheck is
removed. Ask what the `app` service did. You want "it exited" and "the
database was fine".

Then open today with a question rather than a topic: who ran the tests in
`test_app.py` before today? Nobody has, in five days of having them. Ask why.
The honest answer is that running them is a chore, and chores do not happen.

---

## 45 min: Concept and live demo

**Do Part 1 on the projector first.** Run the tests by hand, see seven pass.
Say clearly: everything in the next three hours automates those two
commands, and there is no magic coming. Beginners assume CI is a different
kind of thing; it is not.

Part 1's second command is long, and somebody will ask why they cannot just
type `pip install` like the workflow does. The answer is worth the minute:
on their laptop there is no `pip`, or there is one belonging to a Python too
new for `psycopg[binary]==3.2.3`, and the database is not published to their
laptop at all, because yesterday you taught that the app reaches it by
service name on the Compose network. The runner has none of those problems,
which is the first honest argument for CI they will hear today: the clean
machine is the point.

Do not let anyone run `docker compose run --rm app python -m pytest` and
stop there. It fails with `No module named pytest`, and the image is right
to: it carries neither pytest nor `test_app.py`. The lab's command mounts
the clone and installs the one dependency; the troubleshooting section has
both errors spelled out.

Then write the workflow, explaining the words as you type them. The
distinctions worth drawing out:

- `uses` runs somebody else's prepared step; `run` is a shell command you
  would have typed yourself. `actions/checkout@v4` exists because every
  workflow needs a clone and nobody should write it twice.
- `jobs` run on separate rented machines. `steps` run in order on one.
- `services:` starts extra containers beside the job, which is day 9's `db`
  service in another dialect.

Point at the `options: --health-cmd pg_isready` block and say it out loud:
this is the third time this course has solved "the database is not ready
yet", after Compose's healthcheck and day 7's fifteen-second wait. The
problem does not go away, only the syntax changes.

Then push it live and walk the Actions tab with them: the run, the job, the
steps, and where the log lives.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 6.

Pace markers:

- 15 min in, tests run by hand, seven passing.
- 35 min in, workflow pushed and a first run visible in the Actions tab.
- 55 min in, Part 4 done: red seen, read, and fixed.
- Remainder for the pull request and merge.

Watch for:

- The path. `.github/workflows/ci.yml`, with the leading dot. A file in
  `github/workflows/` produces no error at all, just silence, which is the
  hardest failure for a beginner to diagnose.
- YAML indentation, again. Tell them before they start, not after.
- Students staring at a queued run and assuming it is broken. Runs can wait
  a minute before starting.
- Anyone who skips Part 4 because their tick is already green. Make them
  break it.
- Reviewers approving a pull request with a red check. Say that checking the
  tick is now part of reviewing.

Fast third: the scheduled run in the stretch task, and the question about
why you would test when nothing changed. Push them towards dependencies they
do not control.

---

## 25 min: Breakage clinic

### Breakage 1: nothing runs at all

Put the file in the wrong place on purpose:

```bash
mkdir -p github/workflows
git mv .github/workflows/ci.yml github/workflows/ci.yml
git commit -am "Move the workflow"
git push
```

Then open the Actions tab. **Nothing.** No run, no error, no warning.

Let the silence do the work, the same way day 3's `systemctl start` did. A
tool that says nothing has not told you it worked. Then:

```bash
git ls-files .github
```

Empty output is the diagnosis. Put it back and push, and the run appears.

Mention the second version of the same failure, which they will meet in
their first job: a workflow with `on: push: branches: [main]` does not run on
their branch, and looks equally broken. The silence is the same; the cause is
a filter rather than a path.

### Breakage 2: YAML

Break the indentation of a step on purpose, by un-indenting `uses:` under
`- name:`:

```bash
git commit -am "Break the YAML"
git push
```

GitHub reports it against the file with a line number:

```
.github/workflows/bad.yml:7:6: could not parse as YAML: did not find expected '-' indicator
```

Point out that the line number is the *symptom*, not always the cause: YAML
notices the problem on the line after the one you got wrong. Tell them to
look at the line above the one in the message.

Two rules to leave on the board: two spaces per level, and never a tab.

### Breakage 3: passes here, fails there

This is the breakage worth the most and the one that looks least dramatic.

Remove `requirements-dev.txt` from the install step, keep running the tests,
and push. CI fails:

```
/opt/hostedtoolcache/Python/3.12.8/x64/bin/python: No module named pytest
```

Meanwhile the tests still pass on their laptop, because pytest is installed
there from Part 1.

Ask the room which machine is wrong. The answer, which is worth saying
slowly: **neither.** The project did not declare what it needs, their laptop
happened to have it, and the rented machine did not. The laptop was lying by
being helpful.

Close with the sentence that justifies the whole day: a clean machine that
knows nothing about you is the only honest test of whether a project can be
set up by someone else. That is as true of a cluster on day 12 as it is of
Actions today.

---

## 20 min: Homework brief and questions

Homework is a second deliberate break, and recording how long a run takes.
Insist on question 4: tomorrow's workflow builds a Docker image as well, and
the only way to notice that it is slower is to know today's number.

Point forward: tomorrow the same robot stops at the tests and starts building
their image and publishing it, so that what runs on the cluster on day 12 is
built by the machine rather than by whoever last remembered to type
`docker push`.
