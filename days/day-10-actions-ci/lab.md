# Day 10 Lab: A robot that runs your tests

Your repository has had seven tests in it since day 5, in `test_app.py`, and
nobody has run them. Today a machine runs them on every push, for free,
before anyone reviews your work.

```bash
cd ~/notes-app
git switch main
git pull
git switch -c add-ci
```

---

## Part 1: Run the tests by hand first

You cannot automate something you have never done. Bring up the database
from yesterday and run the tests against it:

```bash
docker compose up -d db
docker compose run --rm --user root -e PYTHONDONTWRITEBYTECODE=1 -v "$PWD":/src -w /src app sh -c "pip install -q --disable-pip-version-check -r requirements-dev.txt && python -m pytest -v -p no:cacheprovider"
```

```
test_app.py::test_health_returns_ok PASSED                               [ 14%]
test_app.py::test_posted_note_comes_back_in_the_list PASSED              [ 28%]
test_app.py::test_post_without_text_is_rejected PASSED                   [ 42%]
test_app.py::test_home_page_is_html PASSED                               [ 57%]
test_app.py::test_home_page_lists_the_notes PASSED                       [ 71%]
test_app.py::test_home_page_names_the_container_it_is_running_in PASSED  [ 85%]
test_app.py::test_the_form_adds_a_note_and_redirects_home PASSED         [100%]

7 passed in 0.20s
```

Seven tests, passing. Read `test_app.py` now; it is short. Two of them are
worth stopping on. `test_post_without_text_is_rejected` checks that a note
with no text is **rejected**, which is a test that a mistake is handled
rather than that the happy path works. And
`test_home_page_names_the_container_it_is_running_in` is the page you have
been opening in your browser, checked by a machine that has no browser: it
asks for the HTML and looks for the hostname in it.

Now go back and read that second command, because it is long and none of it
is decoration:

| Part | Why it is there |
|---|---|
| `--user root` | pytest has to be installed into the image's virtualenv, and the image runs as the `notes` user, who cannot write there. |
| `-v "$PWD":/src -w /src` | the image contains `app.py` and nothing else. Your tests are in your clone, so the clone is mounted in and used as the working directory. |
| `pip install -r requirements-dev.txt` | the shipped image does not have pytest in it, on purpose. That split is why `requirements-dev.txt` exists. |
| `PYTHONDONTWRITEBYTECODE`, `-p no:cacheprovider` | stop a root process writing cache directories into your repository. |

The thing the command does **not** have to say is where the database is.
`docker compose run` puts the container on the same network as `db` and
hands it the same `DATABASE_URL` your `app` service gets, so `db:5432`
resolves. That is yesterday's work paying for itself.

One side effect worth noticing: these tests write into the same database
your app is using, so refresh the page and you will find notes written by
the test suite. CI will use a throwaway database instead, which you will see
in Part 2.

If you would rather run the tests against a Python on your laptop, you can,
but it costs two things that teach you nothing today: a `ports:` mapping on
the `db` service, because day 9 deliberately never published 5432 to your
machine, and a Python 3.12 virtualenv, because `psycopg[binary]==3.2.3` has
no wheel for anything newer. The container is the shorter road.

Those two commands are everything today automates. There is no magic
coming.

---

## Part 2: The file, and its path

The path is not a suggestion. It must be exactly this:

```bash
mkdir -p .github/workflows
nano .github/workflows/ci.yml
```

```yaml
name: CI

on:
  push:
  pull_request:

jobs:
  test:
    name: Run the tests
    runs-on: ubuntu-latest

    services:
      postgres:
        image: postgres:16
        env:
          POSTGRES_USER: postgres
          POSTGRES_PASSWORD: postgres
          POSTGRES_DB: notes_test
        ports:
          - 5432:5432
        options: >-
          --health-cmd pg_isready
          --health-interval 2s
          --health-timeout 3s
          --health-retries 20

    steps:
      - name: Get the code
        uses: actions/checkout@v4

      - name: Install Python
        uses: actions/setup-python@v5
        with:
          python-version: "3.12"

      - name: Install the dependencies
        run: pip install -r requirements.txt -r requirements-dev.txt

      - name: Run the tests
        run: python -m pytest -v
        env:
          DATABASE_URL: postgresql://postgres:postgres@localhost:5432/notes_test
```

Read it before you push it. The vocabulary, which is most of today:

| Word | What it is |
|---|---|
| `on:` | what makes this run. Here: any push, and any pull request. |
| `jobs:` | one or more jobs. Jobs run on separate machines, in parallel. |
| `runs-on:` | which machine GitHub should rent for you. |
| `steps:` | the things the job does, in order, on one machine. |
| `uses:` | run somebody else's prepared step. |
| `run:` | run a shell command, exactly as you would type it. |
| `services:` | extra containers alongside the job, thrown away afterwards. |

`uses` and `run` are the pair worth separating. `actions/checkout@v4` is
somebody else's step that clones your repository, because every workflow
needs it and nobody should write it twice. The two `run:` steps are Part 1
without a container around it: the runner has a Python 3.12 of its own, so
it installs both requirements files, where the image already carried the
first one, and then runs the same pytest. And look at the
database the job points at: `notes_test`, created with the job and thrown
away with it, so the tests never write into anything anybody is using.

Look at the `options:` block on the service. It is day 9's healthcheck in
another dialect: wait until `pg_isready` answers before starting the job.
Third time you have met this problem.

---

## Part 3: Watch it run

```bash
git add .github/workflows/ci.yml
git commit -m "Run the tests on every push"
git push -u origin add-ci
```

Go to your repository on GitHub and click the **Actions** tab. There is a
run, in progress, named after your commit message.

Click into it, click the `Run the tests` job, and expand the steps. You are
watching a machine do Part 1, on a computer you do not own, for free.

Wait for the green tick. Then open the pull request: GitHub shows the check
result right there, above the merge button.

---

## Part 4: Break it on purpose

A green tick you have never seen go red tells you nothing.

```bash
nano test_app.py
```

Change the first test so it expects the wrong thing:

```python
    assert response.get_json() == {"status": "fine"}
```

```bash
git commit -am "Break a test deliberately"
git push
```

Back in Actions, the run goes red. Click into the failed step and read the
output:

```
E       AssertionError: assert {'status': 'ok'} == {'status': 'fine'}
```

The log tells you exactly what it expected and what it got. Look at your
pull request now: the failing check is shown next to the merge button, and
anybody reviewing can see the branch is broken without running anything.

Put it back:

```bash
nano test_app.py
git commit -am "Fix the deliberately broken test"
git push
```

Green again. That red-then-green cycle is the entire point of today.

---

## Part 5: Merge it

Get the pull request reviewed by a neighbour as usual. Tell them to check
the green tick before approving; that is now part of reviewing.

Merge, then:

```bash
git switch main
git pull
```

Notice that the merge into `main` triggers another run, because `on: push`
includes `main`. From now on, every push to any branch in your repository
runs these tests.

---

## Part 6: What this is actually for

Three things, and none of them are about tests specifically:

- **It runs on a machine that is not yours.** If it passes for you and fails
  there, your laptop has something the project does not declare. That is a
  real bug and today is how you find it.
- **It runs every time, not when someone remembers.** A check that depends on
  discipline eventually fails.
- **It runs before the merge, not after.** A broken `main` stops being
  everybody's problem.

Tomorrow the same machine builds your Docker image and publishes it, which
is the other half.

---

## Stretch task

Make the workflow also run on a schedule, once a day.

```yaml
on:
  push:
  pull_request:
  schedule:
    - cron: "0 6 * * *"
```

Then answer: why would anyone want tests to run when nothing has changed?
There is a real answer, and it has to do with the things your project depends
on that you do not control.

---

## Catch-up block

Missed today? This gets you to the state day 11 starts from: a working CI
workflow on `main`.

```bash
cd ~/notes-app
git switch main
git pull
mkdir -p .github/workflows
```

Type the workflow from Part 2 into `.github/workflows/ci.yml`, then:

```bash
git add .github/workflows/ci.yml
git commit -m "Run the tests on every push"
git push
```

Check the Actions tab shows a green run. Then do Part 4 by hand, breaking a
test and watching it go red, because a green tick you have not seen fail is
not worth having.

---

## Reset block

Workflow failing and you cannot see why?

```bash
cd ~/notes-app
git switch main
git pull
git log --oneline -3
```

Then, on GitHub, Actions tab, open the most recent failed run and read the
**first** red step, not the last one. Everything after a failure is noise.

To start the workflow over from a known-good state, copy the file from Part 2
again exactly, commit, and push. The file is the only state there is; there
is nothing on GitHub's side to clean up.

---

## If you see this error, do this

**Nothing appears in the Actions tab at all.**
The file is in the wrong place. It must be `.github/workflows/ci.yml`, with
the dot, both directories, and inside your repository root. Check with
`git ls-files .github`.

```
Invalid workflow file: .github/workflows/ci.yml#L7
could not parse as YAML: did not find expected '-' indicator
```
Indentation. The message gives you the line number. Two spaces per level,
never a tab, and `- name:` lines line up with each other.

```
zsh: command not found: pip
```
On your own machine, in Part 1. There is no `pip` on a stock Mac, and the
`pip3` a Mac may have belongs to a Python too new for this app's pins. Use
Part 1's `docker compose run` command; the Python inside the image is the
right one and is already there.

```
/venv/bin/python: No module named pytest
```
On your own machine, in Part 1, and it is the image telling the truth: it
ships `requirements.txt` only, and it does not carry `test_app.py` either.
Running `docker compose run --rm app python -m pytest` on its own finds
neither the tool nor the tests. Part 1's full command mounts your clone and
installs the test dependency; use all of it.

```
/opt/hostedtoolcache/Python/3.12.8/x64/bin/python: No module named pytest
```
The same words, but the path says `hostedtoolcache`, so this one is GitHub's
machine, not yours. The dependency is not installed in CI. Yours is in
`requirements-dev.txt`, so the install step must mention both files.

```
psycopg.OperationalError: connection failed: connection to server at "127.0.0.1", port 5432 failed: Connection refused
```
Day 9, in a new place. Either the `services:` block is missing, or its
`ports:` mapping is, or the job started before Postgres was ready, which the
`--health-cmd` options prevent.

```
Error: Process completed with exit code 1.
```
Not the error. It is the last line of a failed step. Scroll **up** to the
first red thing; that is the actual failure.

**The tests pass on my laptop and fail in CI.**
That is the workflow doing its job. Something is installed on your machine
that is not declared in `requirements.txt`, or you have a file that is not
committed. Check `git status`.

---

## Homework

1. Confirm `main` has a green run in the Actions tab.
2. Break a different test than the one you broke in class, push, and read
   the failure. Write down the line of the log that told you what was wrong.
3. Fix it, push, and confirm green.
4. Look at the **Actions** tab and write down how long a run takes. You will
   compare that number tomorrow.
5. Bring your answer to question 2 and 4 to the next session.

Tomorrow's workflow does more work than today's, and knowing today's number
is how you will notice.
