# 15-Day DevOps Batch Materials — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the teaching materials for all 15 sessions — instructor run-of-show, student handout, deliberate breakages, homework and recovery sheet per day — plus the teaching app, Kubernetes manifests and Helm chart the back half needs.

**Architecture:** Two files per day. `session.md` is the instructor's run-of-show (timings, what to type, what to say, the breakages performed live). `lab.md` is the student handout (commands with expected output they can self-check). Days are built just ahead of delivery because day 1 is the day this plan is written. Every command sequence is dry-run in a throwaway container before it is taught.

**Tech Stack:** Ubuntu 24.04 (LXD containers on the instructor's VPS), bash, git, GitHub + GitHub Actions + GHCR, Docker and Docker Compose, kind, kubectl, Helm, k3s (shared-cluster fallback), Python Flask + Postgres (teaching app), Prometheus + Grafana (day 15 demo only).

**Spec:** `docs/2026-12-15-devops-15day-design.md`

## Global Constraints

- Day structure is fixed for all 15 days: 15 min recap / 45 min concept + live demo / 75 min student lab / 25 min breakage clinic / 20 min homework brief. Day 1 only: the 45 min concept slot is spent on setup instead.
- Audience is absolute beginners. No command appears in a handout that has not been typed on screen first.
- Students work in one LXD container each on the instructor's VPS over SSH, days 1-6. The instructor provisions these; materials assume they exist and never instruct a student to create one.
- Laptops are needed only from day 7 (Docker) onward. Career changers, own machines, full admin rights.
- Kubernetes: students whose laptops allow it run `kind` locally; the rest get a namespace on the shared k3s cluster. **Every manifest from day 12 onward is namespaced**, so identical YAML works in both places.
- GitHub: batch organisation, public student repos, images to GHCR. Never Docker Hub.
- Teaching app is Python Flask + one Postgres. Students never write application code.
- Out of scope, never introduced: any cloud provider, ArgoCD, Terraform, Ansible, CKA exam material.
- **Every `lab.md` must contain all four of:** a catch-up block (one paste that brings a student who missed yesterday to today's starting state), a reset block (how to get back to a known-good state after breaking things at home), a stretch task (for the fast third of the room), and commands in plain ASCII only — no smart quotes, no em dashes, no command split across lines by wrapping.
- Dry-runs happen in a local throwaway container, not on the instructor's VPS, which is managed separately and is not touched by this plan.

## Review Focus

- **A student misses a whole day.** Without a catch-up paste, they are lost for the rest of the block, not just one session. Pinned in Task 1, which establishes the block's format; required in every day thereafter by Global Constraints.
- **A student arrives with a broken environment.** Recovery has to fit the 15-minute recap, not eat the lab. Verified in Task 1 by destroying the container and restoring from the reset block against a stopwatch.
- **Copy-paste silently fails.** Beginners cannot see why a smart quote or a wrapped line broke a command, and will blame themselves. Verified in Task 1 by an automated check over every handout's code blocks, re-run in each later task.
- **The fast third finishes early.** Bored students wander off-script and break things; on days 1-6 they are on shared infrastructure when they do. Every lab carries a stretch task.
- **Windows and macOS diverge.** They only diverge on day 1 (SSH client) and days 7-9 (Docker Desktop). Both paths are written and checked in Task 1 and Task 8; everywhere else the environment is identical because it is a Linux container.

---

### Task 1: Day 1 — Shell, paths, files (TODAY)

**Files:**
- Create: `days/day-01-shell/session.md`, `days/day-01-shell/lab.md`
- Create: `tools/check-handout.sh`

**Interfaces:**
- Consumes: a student with a laptop, an SSH address and a password.
- Produces: every student connected to their container, able to navigate the filesystem, create and read files, and edit in nano. This is the starting state Task 2 consumes.

- [ ] **Step 1: Write `lab.md` covering, in order:** connecting over SSH (Windows Terminal and macOS Terminal both shown), with a fallback path per the spec for the case where server accounts are not ready in time — macOS Terminal or Git Bash on Windows, local filesystem only, which covers everything in this day but nothing from day 2 onward, `pwd`, `ls`, `ls -la`, `cd` with absolute and relative paths, `~` and `..`, `mkdir`, `touch`, `cat`, `nano` save-and-exit, `cp`, `mv`, `rm`. Each command gets its expected output printed beneath it.
- [ ] **Step 2: Write the four required blocks into `lab.md`** — catch-up (for day 1 this is the setup steps themselves), reset, stretch task (build a three-level directory tree and a file in the deepest one, using only absolute paths), and the ASCII rule applied.
- [ ] **Step 3: Write `tools/check-handout.sh`** — takes a markdown path, exits non-zero if any fenced code block contains a smart quote, an em dash, or a trailing backslash continuation. Prints the offending line.
- [ ] **Step 4: Run the checker against `lab.md`**

Run: `bash tools/check-handout.sh days/day-01-shell/lab.md`
Expected: exit 0, no output.

- [ ] **Step 5: Dry-run every command in `lab.md` in a clean container**

Run: `docker run --rm -it ubuntu:24.04 bash`
Expected: every command produces the output the handout claims. Fix the handout where it does not.

- [ ] **Step 6: Write `session.md`** — the 15/45/75/25/20 timings with setup in the 45, what to say about what a shell actually is, and these three breakages for the clinic: (a) `cd documents` fails on a capitalised directory, and a filename with a space breaks a command; (b) "my file disappeared" — the student is in a different directory, found with `pwd`; (c) nano appears to save nothing, because it wrote to a directory the student was not in.
- [ ] **Step 7: Verify each breakage reproduces and its fix resolves it, in the same container**

Expected: all three reproduce from a clean state and are fixed by the documented fix.

- [ ] **Step 8: Time the reset block**

Expected: destroying and restoring to the day-1 end state completes inside 15 minutes.

- [ ] **Step 9: Commit**

```bash
git init
git add days/day-01-shell tools/check-handout.sh docs
git commit -m "docs: day 1 shell session, lab and handout checker"
```

---

### Task 2: Day 2 — Permissions, users, sudo, packages, processes

**Files:**
- Create: `days/day-02-permissions/session.md`, `days/day-02-permissions/lab.md`

**Interfaces:**
- Consumes: day 1 end state.
- Produces: students can read `ls -l` output, change ownership and modes, use `sudo` deliberately, install a package, and find and stop a running process.

- [ ] **Step 1: Write `lab.md` covering:** `ls -l` field by field, `chmod` numeric and symbolic, `chown`, `whoami`, `id`, `sudo` and why it is not a prefix you add until it works, `apt update` and `apt install`, `ps aux`, `top`, `kill`. Expected output beneath each.
- [ ] **Step 2: Add the four required blocks**, stretch task: write a shell script, make it executable, and run it from an absolute path.
- [ ] **Step 3: Run the handout checker**

Run: `bash tools/check-handout.sh days/day-02-permissions/lab.md`
Expected: exit 0.

- [ ] **Step 4: Dry-run every command in a clean `ubuntu:24.04` container**

Expected: output matches the handout. Note that `apt install` of a large package is replaced by one small package per the spec's CPU-contention lever.

- [ ] **Step 5: Write `session.md`** with these three breakages: (a) `./script.sh` gives Permission denied because the execute bit is missing; (b) editing a root-owned file without `sudo` loses the edit on save; (c) `apt install` fails because `apt update` was never run, and separately because a dpkg lock is held.
- [ ] **Step 6: Verify all three breakages reproduce and resolve**
- [ ] **Step 7: Commit**

```bash
git add days/day-02-permissions
git commit -m "docs: day 2 permissions, users and processes"
```

---

### Task 3: Day 3 — Logs, systemd, SSH, long-running services

**Files:**
- Create: `days/day-03-services/session.md`, `days/day-03-services/lab.md`

**Interfaces:**
- Consumes: day 2 end state.
- Produces: students can start and stop a service, read `journalctl` to find out why it failed, and SSH using a key instead of a password.

- [ ] **Step 1: Write `lab.md` covering:** `systemctl status/start/stop/enable`, writing one minimal unit file, `journalctl -u`, `journalctl -f`, `/var/log`, `ssh-keygen`, `~/.ssh/authorized_keys`, key permissions.
- [ ] **Step 2: Add the four required blocks**, stretch task: write a unit for a script that logs the time every 10 seconds, and follow it in journalctl.
- [ ] **Step 3: Run the handout checker**
- [ ] **Step 4: Dry-run in a systemd-capable container**

Run: `docker run --rm -it --privileged jrei/systemd-ubuntu:24.04`
Expected: unit starts, `journalctl -u` shows its output. If systemd in Docker proves unreliable, dry-run on a local Multipass VM instead and note which was used.

- [ ] **Step 5: Write `session.md`** with these three breakages: (a) the service will not start and the answer is in `journalctl`, not in guessing — a wrong `ExecStart` path; (b) the service reports active but nothing is listening, because the unit starts the wrong binary; (c) SSH refuses the key because the private key is mode 644 instead of 600.
- [ ] **Step 6: Verify all three reproduce and resolve**
- [ ] **Step 7: Commit**

```bash
git add days/day-03-services
git commit -m "docs: day 3 systemd, logs and SSH keys"
```

---

### Task 4: Day 4 — Networking

**Files:**
- Create: `days/day-04-networking/session.md`, `days/day-04-networking/lab.md`

**Interfaces:**
- Consumes: day 3 end state, including a running service from the day 3 unit file.
- Produces: students can answer "why can't I reach it" with a fixed sequence instead of guessing. That sequence is reused on days 9, 11 and 13.

- [ ] **Step 1: Write `lab.md` covering:** IP addresses and `ip a`, what a port is, `ss -tlnp` to see what is listening, `curl` against a local port, DNS and `dig`/`getent hosts`, `/etc/hosts`, `ufw` basics.
- [ ] **Step 2: Write the troubleshooting sequence as a numbered card** students keep: is the process running, is it listening on the port, is it listening on the right interface, can I reach it locally, can I reach it remotely, does the name resolve. This card is referenced by later days.
- [ ] **Step 3: Add the four required blocks**, stretch task: serve a file on a non-standard port and reach it from a classmate's container.
- [ ] **Step 4: Run the handout checker**
- [ ] **Step 5: Dry-run every command in a clean container**
- [ ] **Step 6: Write `session.md`** with these three breakages: (a) connection refused versus timeout, and what each one tells you — service down versus firewall dropping; (b) the name does not resolve but the IP works; (c) the port is already in use by something else.
- [ ] **Step 7: Verify all three reproduce and resolve**
- [ ] **Step 8: Commit**

```bash
git add days/day-04-networking
git commit -m "docs: day 4 networking and the troubleshooting card"
```

---

### Task 5: The teaching app and starter repository

**Files:**
- Create: `app/app.py`, `app/requirements.txt`, `app/README.md`, `app/.gitignore`

**Interfaces:**
- Consumes: nothing. Built before day 5 because days 5 and 6 version this code, and days 8-15 build, ship and deploy it.
- Produces: a Flask application exposing `GET /health` returning `{"status":"ok"}`, `GET /notes` returning a JSON list, and `POST /notes` accepting `{"text": "..."}`. It reads `DATABASE_URL` from the environment and listens on the port in `PORT`, defaulting to 8080. These exact names are used by every later task.

- [ ] **Step 1: Write `app/app.py`** with the three routes above, Postgres via `psycopg`, table created on startup if absent. Keep it under 80 lines; students read this file on day 5 and must not be frightened by it.
- [ ] **Step 2: Write `app/requirements.txt`** pinning flask and psycopg to exact versions.
- [ ] **Step 3: Verify it runs against a throwaway Postgres**

Run: `docker run -d --name pg -e POSTGRES_PASSWORD=dev -p 5432:5432 postgres:16` then start the app with `DATABASE_URL` pointing at it.
Expected: `curl localhost:8080/health` returns `{"status":"ok"}`; a POST to `/notes` then a GET returns the posted note.

- [ ] **Step 4: Verify the failure mode students will hit on day 9**

Expected: with `DATABASE_URL` unset, the app fails with a clear message naming the missing variable, not a stack trace. Fix the app if it does not.

- [ ] **Step 5: Write `app/README.md`** — what the app does, how to run it, in language a day-5 beginner can read.
- [ ] **Step 6: Commit**

```bash
git add app
git commit -m "feat: teaching app, flask notes API with postgres"
```

---

### Task 6: Day 5 — Git

**Files:**
- Create: `days/day-05-git/session.md`, `days/day-05-git/lab.md`

**Interfaces:**
- Consumes: day 4 end state, and `app/` from Task 5.
- Produces: students have a local git repository containing the app, with commits, a branch, a resolved merge conflict, and a `.gitignore`.

- [ ] **Step 1: Write `lab.md` covering:** `git init`, `git status` read as a sentence, `git add`, `git commit`, `git log --oneline`, `git diff`, `git branch`, `git switch`, `git merge`, resolving one conflict by hand, `.gitignore`, `git restore` and `git revert` for undoing.
- [ ] **Step 2: Add the four required blocks**, stretch task: find the commit that introduced a given line using `git log -S`.
- [ ] **Step 3: Run the handout checker**
- [ ] **Step 4: Dry-run the whole sequence in a clean container**

Expected: the conflict in step 1 reproduces exactly as written, including the conflict markers the handout shows.

- [ ] **Step 5: Write `session.md`** with these three breakages: (a) a merge conflict, deliberately caused, with the marker anatomy read out loud; (b) a secret was committed — add `.gitignore`, remove it from the index, and say plainly that the history still holds it; (c) detached HEAD after checking out a commit, and how to get back.
- [ ] **Step 6: Verify all three reproduce and resolve**
- [ ] **Step 7: Commit**

```bash
git add days/day-05-git
git commit -m "docs: day 5 git fundamentals"
```

---

### Task 7: Day 6 — GitHub

**Files:**
- Create: `days/day-06-github/session.md`, `days/day-06-github/lab.md`

**Interfaces:**
- Consumes: day 5 end state (a local repo with the app in it).
- Produces: every student has a public repository in the batch organisation containing the app, has opened a pull request, and has reviewed a partner's. Images pulled in advance for day 7.

- [ ] **Step 1: Write `lab.md` covering:** creating the repo in the batch org, `git remote add`, SSH key added to GitHub (reusing the key from day 3), `git push`, `git pull`, branch-and-pull-request flow, reviewing a partner's PR, merging.
- [ ] **Step 2: Add a pre-day-7 step to the homework:** pull `python:3.12-slim`, `postgres:16` and `nginx:alpine` at home tonight, per the spec's wifi lever. State plainly that skipping it costs the room 40 minutes tomorrow.
- [ ] **Step 3: Add the four required blocks**, stretch task: open a PR that changes only the README and get it reviewed and merged.
- [ ] **Step 4: Run the handout checker**
- [ ] **Step 5: Dry-run the push and PR flow against a real scratch repository**

Expected: every step works from a container with only the day-3 SSH key available.

- [ ] **Step 6: Write `session.md`** with these three breakages: (a) push rejected, non-fast-forward, and why `--force` is not the lesson; (b) Permission denied (publickey) because the key was never added to GitHub; (c) the pull request is empty because the work was committed to main instead of a branch.
- [ ] **Step 7: Verify all three reproduce and resolve**
- [ ] **Step 8: Commit**

```bash
git add days/day-06-github
git commit -m "docs: day 6 github, pull requests and peer review"
```

---

### Task 8: Day 7 — Docker, running containers

**Files:**
- Create: `days/day-07-docker-run/session.md`, `days/day-07-docker-run/lab.md`
- Create: `days/day-07-docker-run/install.md`

**Interfaces:**
- Consumes: day 6 end state. First day laptops matter: Docker Desktop on both macOS and Windows.
- Produces: students can run, list, inspect, log, exec into and remove containers, and can map a port and mount a volume.

- [ ] **Step 1: Write `install.md`** — Docker Desktop on macOS and on Windows, with the WSL2 backend note for Windows, and a verification command whose output is printed.
- [ ] **Step 2: Write `lab.md` covering:** `docker run`, `-d`, `-p`, `--name`, `docker ps` and `ps -a`, `docker logs`, `docker exec -it`, `docker stop` and `rm`, `-v` for a volume, `docker image ls`.
- [ ] **Step 3: Add the four required blocks**, stretch task: run Postgres with a volume, write data, destroy the container, prove the data survived.
- [ ] **Step 4: Run the handout checker**
- [ ] **Step 5: Dry-run every command on both a macOS and a Windows path where they differ**

Expected: the volume mount path syntax is correct for both; note any divergence in `install.md` rather than mid-lab.

- [ ] **Step 6: Write `session.md`** with these three breakages: (a) port is already allocated; (b) the container exits immediately, because the process it runs is not in the foreground; (c) the data is gone after `docker rm`, because there was no volume.
- [ ] **Step 7: Verify all three reproduce and resolve**
- [ ] **Step 8: Commit**

```bash
git add days/day-07-docker-run
git commit -m "docs: day 7 running containers"
```

---

### Task 9: Day 8 — Dockerfile and registry

**Files:**
- Create: `days/day-08-dockerfile/session.md`, `days/day-08-dockerfile/lab.md`
- Create: `app/Dockerfile`, `app/.dockerignore`

**Interfaces:**
- Consumes: day 7 end state and `app/` from Task 5.
- Produces: a multi-stage `Dockerfile` that builds the app, and the image pushed to GHCR under the student's own namespace. Task 12 and Task 13 consume that image reference.

- [ ] **Step 1: Write `app/Dockerfile`** — multi-stage, non-root user, `EXPOSE 8080`, dependencies copied and installed before application code so the layer cache is useful.
- [ ] **Step 2: Verify the image builds and runs**

Run: `docker build -t notes:dev app/` then run it against the throwaway Postgres from Task 5.
Expected: `/health` returns ok. Record the final image size; it is quoted in the handout.

- [ ] **Step 3: Write `lab.md` covering:** each Dockerfile instruction used, build context and why `.dockerignore` matters, reading the layer cache in build output, multi-stage before-and-after sizes, tagging, `docker login ghcr.io`, push.
- [ ] **Step 4: Add the four required blocks**, stretch task: cut the image size further and report the before and after.
- [ ] **Step 5: Run the handout checker**
- [ ] **Step 6: Dry-run the full build-tag-push sequence to a scratch GHCR package**
- [ ] **Step 7: Write `session.md`** with these three breakages: (a) `COPY` fails because the build context is the wrong directory; (b) the code change does not appear in the image, because the cached layer was not busted; (c) every build reinstalls dependencies, because `COPY . .` came before the requirements step.
- [ ] **Step 8: Verify all three reproduce and resolve**
- [ ] **Step 9: Commit**

```bash
git add app/Dockerfile app/.dockerignore days/day-08-dockerfile
git commit -m "docs: day 8 dockerfile, layers and GHCR"
```

---

### Task 10: Day 9 — Compose, app plus database

**Files:**
- Create: `days/day-09-compose/session.md`, `days/day-09-compose/lab.md`
- Create: `app/compose.yaml`, `app/.env.example`

**Interfaces:**
- Consumes: day 8 end state and the built image.
- Produces: the app and Postgres running together, the app reaching the database by service name, configuration supplied by environment. This is the architecture days 12-14 reproduce on Kubernetes.

- [ ] **Step 1: Write `app/compose.yaml`** — two services, the app depending on the database, `DATABASE_URL` referencing the database by service name, a named volume for Postgres data, the password read from the environment rather than hardcoded.
- [ ] **Step 2: Verify the stack comes up from scratch**

Run: `docker compose up -d` in `app/`, then `curl localhost:8080/health`.
Expected: ok. Then `docker compose down -v` and up again, and confirm it still works from clean.

- [ ] **Step 3: Write `lab.md` covering:** services, the default network and name-based service discovery, `depends_on` and why it is not readiness, volumes, `.env`, `compose up/down/logs/ps`.
- [ ] **Step 4: Add the four required blocks**, stretch task: add a second instance of the app on a different port and observe both writing to the same database.
- [ ] **Step 5: Run the handout checker**
- [ ] **Step 6: Write `session.md`** with these three breakages: (a) the app cannot reach the database because the connection string says `localhost` instead of the service name — walk the day 4 troubleshooting card here; (b) the app crashes on first start because Postgres is not accepting connections yet, and `depends_on` did not save it; (c) `DATABASE_URL` is unset, and the error names the missing variable (the behaviour pinned in Task 5, Step 4).
- [ ] **Step 7: Verify all three reproduce and resolve**
- [ ] **Step 8: Mark the cuttable section in `session.md`**

Day 9 is the second compressible day. Mark which 25 minutes get dropped if
the batch is behind — the second-instance stretch work and the volume
deep-dive — keeping service-name discovery and environment configuration,
which days 12-14 depend on.

- [ ] **Step 9: Commit**

```bash
git add app/compose.yaml app/.env.example days/day-09-compose
git commit -m "docs: day 9 compose, app and database together"
```

---

### Task 11: Day 10 — GitHub Actions, continuous integration

**Files:**
- Create: `days/day-10-actions-ci/session.md`, `days/day-10-actions-ci/lab.md`
- Create: `.github/workflows/ci.yml`, `app/test_app.py`

**Interfaces:**
- Consumes: day 9 end state and the student's GitHub repository from day 6.
- Produces: a workflow that runs the app's tests on every push and on pull requests. Task 12 extends this file.

- [ ] **Step 1: Write `app/test_app.py`** — two tests against `/health` and the notes round-trip, runnable with `pytest`, using a Postgres service container.
- [ ] **Step 2: Write `.github/workflows/ci.yml`** — triggers on push and pull_request, one job, checkout, Python setup, install, pytest, with a Postgres service.
- [ ] **Step 3: Verify the workflow passes on a scratch repository**

Expected: a green run on push, and a green run on a pull request. Record the run duration; it is quoted in the handout.

- [ ] **Step 4: Write `lab.md` covering:** workflow file location and why the path is exact, `on` triggers, jobs and steps, actions versus commands, reading a failed run's log, service containers.
- [ ] **Step 5: Add the four required blocks**, stretch task: make the workflow run on a schedule as well, and explain when that is useful.
- [ ] **Step 6: Run the handout checker**
- [ ] **Step 7: Write `session.md`** with these three breakages: (a) nothing runs, because the file is in the wrong directory or the branch filter excludes the branch; (b) the run fails instantly on a YAML indentation error, and how to read that message; (c) tests pass locally and fail in CI because a dependency was installed locally but is not in `requirements.txt`.
- [ ] **Step 8: Verify all three reproduce and resolve**
- [ ] **Step 9: Commit**

```bash
git add .github/workflows/ci.yml app/test_app.py days/day-10-actions-ci
git commit -m "docs: day 10 github actions CI"
```

---

### Task 12: Day 11 — GitHub Actions, build and publish

**Files:**
- Create: `days/day-11-actions-cd/session.md`, `days/day-11-actions-cd/lab.md`
- Create: `.github/workflows/build.yml`

**Interfaces:**
- Consumes: day 10 end state, the `Dockerfile` from Task 9.
- Produces: every push to main builds the image and pushes it to GHCR tagged with the commit SHA and `latest`. Task 13 deploys an image published by this workflow.

- [ ] **Step 1: Write `.github/workflows/build.yml`** — on push to main, `permissions: packages: write`, login to GHCR with the built-in token, build and push tagged with both the SHA and `latest`, with build cache enabled.
- [ ] **Step 2: Verify it publishes**

Expected: the package appears in GHCR with both tags, and `docker pull` of the SHA tag succeeds from a clean machine.

- [ ] **Step 3: Write `lab.md` covering:** `permissions` and the built-in `GITHUB_TOKEN`, repository secrets and when you need one, why tagging by commit SHA matters, caching, artifacts.
- [ ] **Step 4: Add the four required blocks**, stretch task: add a job that fails the build if the image exceeds a size threshold.
- [ ] **Step 5: Run the handout checker**
- [ ] **Step 6: Write `session.md`** with these three breakages: (a) denied pushing to GHCR, because `packages: write` is missing; (b) a secret is empty in a pull request from a fork, and why that is deliberate; (c) the deployed image is not the code just pushed, because everything is tagged `latest`.
- [ ] **Step 7: Verify all three reproduce and resolve**
- [ ] **Step 8: Commit**

```bash
git add .github/workflows/build.yml days/day-11-actions-cd
git commit -m "docs: day 11 building and publishing images"
```

---

### Task 13: Day 12 — Kubernetes, pods and deployments

**Files:**
- Create: `days/day-12-k8s-basics/session.md`, `days/day-12-k8s-basics/lab.md`
- Create: `days/day-12-k8s-basics/install.md`
- Create: `manifests/namespace.yaml`, `manifests/deployment.yaml`

**Interfaces:**
- Consumes: day 11 end state and an image published to GHCR.
- Produces: a cluster per student (local `kind`, or a namespace on the shared k3s), running a deployment of their own image. Every manifest carries an explicit namespace so the same file works in both environments.

- [ ] **Step 1: Write `install.md`** — `kind` and `kubectl` on macOS and Windows, a cluster-create command, a verification command with its expected output, and the minimum free RAM. Include the decision rule for who uses the shared cluster instead, and how they get their namespace and kubeconfig from the instructor.
- [ ] **Step 2: Write `manifests/namespace.yaml` and `manifests/deployment.yaml`** — the deployment names the student's GHCR image by SHA tag, one replica, explicit `namespace` on every object.
- [ ] **Step 3: Verify against a real kind cluster**

Run: `kind create cluster`, apply both manifests, `kubectl -n <ns> get pods`.
Expected: pod reaches Running. Confirm the same manifests apply cleanly to a k3s cluster with a different namespace value.

- [ ] **Step 4: Write `lab.md` covering:** what the control plane does and why anyone wants this, pods versus deployments, `kubectl apply`, `get`, `describe`, `logs`, `exec`, `delete`, and `-n` on every single command.
- [ ] **Step 5: Add the four required blocks**, stretch task: scale to three replicas and watch the pods appear.
- [ ] **Step 6: Run the handout checker**
- [ ] **Step 7: Write `session.md`** with these three breakages: (a) `ImagePullBackOff`, because the image is private or the tag does not exist — `describe` tells you which; (b) `CrashLoopBackOff`, where the answer is in `kubectl logs`, not in the pod list; (c) "nothing is there", because the student applied to the default namespace and is looking at their own.
- [ ] **Step 8: Verify all three reproduce and resolve**
- [ ] **Step 9: Commit**

```bash
git add manifests days/day-12-k8s-basics
git commit -m "docs: day 12 kubernetes basics"
```

---

### Task 14: Day 13 — Services, ingress, configuration, probes

**Files:**
- Create: `days/day-13-k8s-networking/session.md`, `days/day-13-k8s-networking/lab.md`
- Create: `manifests/service.yaml`, `manifests/ingress.yaml`, `manifests/configmap.yaml`, `manifests/secret.example.yaml`, `manifests/postgres.yaml`
- Modify: `manifests/deployment.yaml` (add probes, from Task 13)

**Interfaces:**
- Consumes: day 12 end state (a running deployment).
- Produces: the app reachable through a service and ingress, configured by ConfigMap and Secret, with liveness and readiness probes, talking to Postgres in the cluster. This is the full running system Task 16 reproduces from scratch.

- [ ] **Step 1: Write the manifests** — a ClusterIP service selecting the deployment's labels, an ingress (host-based, so the shared cluster can route per student), a ConfigMap for non-secret settings, a Secret example for the database password, and a Postgres deployment plus service.
- [ ] **Step 2: Add probes to `manifests/deployment.yaml`** — liveness and readiness both on `/health`, with a readiness delay that accounts for Postgres not being up yet.
- [ ] **Step 3: Verify the whole stack on kind**

Expected: `curl` through the ingress returns the notes list; a note POSTed survives deleting the app pod.

- [ ] **Step 4: Write `lab.md` covering:** services and label selectors, `kubectl get endpoints` as the proof a selector matched, ingress and host routing, ConfigMap versus Secret and that a Secret is only base64, probes and what each one does, and the day 4 troubleshooting card applied to a cluster.
- [ ] **Step 5: Add the four required blocks**, stretch task: change a ConfigMap value and discover the pod does not pick it up until restarted.
- [ ] **Step 6: Run the handout checker**
- [ ] **Step 7: Write `session.md`** with these three breakages: (a) the service has no endpoints, because its selector does not match the pod labels; (b) the app cannot authenticate to Postgres, because the Secret key name does not match the environment variable; (c) the pod is Running but never Ready, and traffic never arrives, because the readiness probe points at a path that does not exist.
- [ ] **Step 8: Verify all three reproduce and resolve**
- [ ] **Step 9: Commit**

```bash
git add manifests days/day-13-k8s-networking
git commit -m "docs: day 13 services, ingress, config and probes"
```

---

### Task 15: Day 14 — Rollouts, limits, and Helm

**Files:**
- Create: `days/day-14-rollouts-helm/session.md`, `days/day-14-rollouts-helm/lab.md`
- Create: `chart/Chart.yaml`, `chart/values.yaml`, `chart/templates/` (deployment, service, ingress, configmap, secret)

**Interfaces:**
- Consumes: day 13 end state (the full stack running from raw manifests).
- Produces: the same stack installable with one `helm install`, with image tag, replica count, and hostname as values. Task 16 offers this as the fast path.

- [ ] **Step 1: Write `lab.md` first half covering:** `kubectl rollout status`, `rollout history`, `rollout undo`, how a rolling update actually replaces pods, and resource requests and limits.
- [ ] **Step 2: Build `chart/` by templating the day 13 manifests** — image repository and tag, replica count, ingress host, and the Postgres password reference as values. No feature the manifests did not already have.
- [ ] **Step 3: Verify the chart produces the same running system**

Run: `helm install notes ./chart -n <ns>` on a clean kind cluster.
Expected: `helm template` output matches the day 13 manifests in substance, and the installed stack serves the notes endpoint. Then `helm upgrade` with a new image tag and confirm the rollout.

- [ ] **Step 4: Write `lab.md` second half covering:** what a chart is, `values.yaml`, templating, `helm install/upgrade/rollback/uninstall`, and `helm template` for seeing what you are about to apply.
- [ ] **Step 5: Add the four required blocks**, stretch task: add a values flag that turns the ingress off.
- [ ] **Step 6: Run the handout checker**
- [ ] **Step 7: Write `session.md`** with these three breakages: (a) the rollout is stuck because the new pod never becomes ready, and `rollout undo` gets the room back; (b) a pod is `OOMKilled` because the memory limit is too low; (c) a `--set` override appears to do nothing, because the key is nested differently than assumed — `helm template` shows the truth.
- [ ] **Step 8: Verify all three reproduce and resolve**
- [ ] **Step 9: Commit**

```bash
git add chart days/day-14-rollouts-helm
git commit -m "docs: day 14 rollouts, limits and helm"
```

---

### Task 16: Day 15 — Stitch, monitoring demo, capstone

**Files:**
- Create: `days/day-15-capstone/session.md`, `days/day-15-capstone/capstone.md`, `days/day-15-capstone/monitoring-demo.md`

**Interfaces:**
- Consumes: everything. A student arriving on day 15 has a repository, a CI pipeline, a published image, and a chart.
- Produces: each student has deployed the app unaided into a clean namespace, with one changed requirement, and can show it running.

- [ ] **Step 1: Write `capstone.md`** — a fresh clone of their own repository into a clean namespace, and one changed requirement per the spec: a different port, an extra environment variable surfaced through the ConfigMap, and three replicas. State the requirement, not the steps. No command sequence; that is the point of the day.
- [ ] **Step 2: Write the instructor's answer key** inside `session.md` — the command path from clone to running pods, with the time each stage should take, so the instructor knows when a student is stuck rather than slow.
- [ ] **Step 3: Verify the capstone is completable in the time available**

Expected: the full path from clean namespace to three running replicas serving the changed port takes under 75 minutes when done by someone following only `capstone.md`. If it does not, cut the changed requirement down.

- [ ] **Step 4: Write `monitoring-demo.md`** — instructor-driven only, on the instructor's cluster, not student machines: install kube-prometheus-stack, show pod CPU and memory, show the app's restarts, and kill a pod on screen to watch the graph react. 25 minutes, no student lab.
- [ ] **Step 5: Verify the monitoring install works on a clean cluster and the dashboard loads**
- [ ] **Step 6: Write `session.md`** — the day's run of show: 20 min stitch recap walking the whole path from `git push` to running pod on one diagram, 75 min capstone, 25 min monitoring demo, 20 min close and where to go next.
- [ ] **Step 7: Run the handout checker on all day 15 files**
- [ ] **Step 8: Commit**

```bash
git add days/day-15-capstone
git commit -m "docs: day 15 capstone, monitoring demo and course close"
```
