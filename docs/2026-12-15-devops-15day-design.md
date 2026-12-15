# 15-Day Hands-On DevOps Batch — Design

Date: 2026-12-15
Owner: Deepak (instructor)
Status: Awaiting approval
Batch: 10-15 students, in person, career changers on their own laptops
with full administrator rights. Day 1 is 2026-12-15.
Server: Hostinger VPS, KVM 4 plan (4 vCPU, 16 GB RAM, 200 GB NVMe).

## Intent and why

Teach a batch of absolute beginners enough DevOps to ship one application
end to end, in 15 live sessions of 3 hours each (45 live hours total).

Everything is taught live: the instructor types every command on screen,
students type the same commands on their own machines in the same session.
This is not a lecture course. The measure of a day is not "did they
understand it" but "did it run on their machine before they left".

The payoff for the student is a single application they deployed
themselves: source in GitHub, built into an image by GitHub Actions,
running on a Kubernetes cluster. On day 15 they do it unaided.

## Goals

- Every student leaves each day with something working on their own machine.
- By day 15, each student can take a small app from a git repo to a running
  Kubernetes deployment without being walked through it.
- Students can read an error and take the next step themselves: check logs,
  check the port, check permissions, check whether the thing is even running.
- The instructor can run the whole batch live without pre-recorded fallbacks.

## Non-goals

- Cloud providers. No AWS/GCP/Azure accounts, no managed clusters, no
  credit cards. Kubernetes runs locally.
- Terraform, Ansible, and infrastructure-as-code beyond manifests.
- ArgoCD and GitOps. Explicitly dropped by the instructor.
- Writing application code. Students are given the app; this is an ops
  course, not a programming course.
- Production-grade security, HA, cost optimisation, or scale.
- Certification exam preparation (CKA/CKAD).

## Anti-goals

Things that would make this a failure even if every topic got covered:

- Students who can copy-paste commands but cannot debug a container that
  will not start.
- A batch that falls behind by day 6 and spends the back half rushing, so
  the end-to-end deployment — the entire point — gets cut.
- Half the room silently stuck on a broken local setup while the
  instructor teaches to the half that is keeping up.
- A demo that only works on the instructor's machine.

## Constraints

- 15 days, 3 hours a day, 45 live hours. Hard.
- Absolute beginners. Several have never opened a terminal. Shell syntax
  will be forgotten overnight, repeatedly.
- Live delivery, so pace is set by the slowest third of the room, not the
  average.
- No cloud spend assumed.
- Student machines are their own, with whatever OS and RAM they have.
  Kubernetes locally needs roughly 4 GB free RAM.
- Day 1 is 2026-12-15, starting immediately, running on consecutive days.
  There is no lead time to build materials ahead of the batch: each day's
  lab script is built just ahead of its session.

## Approaches

Three ways to pack 45 hours were considered.

**A — One app, one thread.** Pick the app on day 1 and introduce each tool
at the moment the app needs it. Nothing is a throwaway lab, and motivation
stays high because every day visibly advances the student's own app.
Trade-off: shallower per-tool depth, and Linux material that does not
serve the app gets cut.

**C — Spine plus drills.** Two hours a day advancing the app, one hour of
isolated repetition drills. Best retention for beginners. Trade-off:
heaviest prep burden on the instructor and the tightest clock of the
three; monitoring would not survive.

**B — Tool blocks, then stitch (CHOSEN).** Teach each tool in its own
consecutive block, then assemble the full pipeline at the end. Cleaner
teaching of each tool, the lightest prep load, and it matches the
structure of most existing tutorials and reference material the
instructor and students will reach for between sessions.

Chosen by the instructor. The recommendation in conversation was A with a
daily recap drill; the instructor chose B. The known trade-off of B is
recorded under Risks below and is accepted.

## How it is built — decided

**Day structure (3 hours), applies to every day:**

| Minutes | Segment |
|---|---|
| 15 | Recap of yesterday, re-run one command from it |
| 45 | Concept plus instructor live demo on screen |
| 75 | Students do the same thing on their own machines, instructor circulating |
| 25 | Breakage clinic: the day's three most common errors, deliberately caused and fixed |
| 20 | Homework brief and open questions |

The breakage clinic is a fixed segment, not filler. Beginners learn
debugging by seeing a known error produced on purpose and fixed, before
they hit it alone at home.

**Block allocation across 15 days:**

| Days | Block | Sessions |
|---|---|---|
| 1-3 | Linux | 3 |
| 4 | Networking | 1 |
| 5-6 | Git and GitHub | 2 |
| 7-9 | Docker | 3 |
| 10-11 | GitHub Actions | 2 |
| 12-14 | Kubernetes (Helm in the back half of day 14) | 3 |
| 15 | Stitch and capstone, plus monitoring demo | 1 |

**Day-by-day:**

1. Linux I — what a shell is, filesystem and paths, navigating, creating
   and reading files, editing in nano.
2. Linux II — permissions and ownership, users and sudo, package
   management, processes.
3. Linux III — logs, systemd services, SSH into a remote box, running
   something that stays running.
4. Networking — IP addresses, ports, DNS, curl, inspecting listening
   ports, basic firewall, and a troubleshooting sequence they memorise.
5. Git I — repo, commits, branches, merges, conflicts, .gitignore,
   reading history, undoing things.
6. GitHub — remotes, SSH keys, push and pull, pull requests, review flow,
   a branching convention for the batch.
7. Docker I — images versus containers, running containers, ports,
   volumes, logs, exec into a container.
8. Docker II — writing a Dockerfile, building, layers and cache,
   multi-stage builds, pushing to a registry.
9. Docker III — Compose, the app plus its backing service, container
   networking, environment variables and secrets.
10. GitHub Actions I — workflow syntax, triggers, jobs and steps, a CI
    pipeline that lints and tests on every push.
11. GitHub Actions II — building and pushing the image to the registry,
    repository secrets, caching, artifacts.
12. Kubernetes I — why it exists, cluster architecture, local cluster,
    pods, deployments, kubectl as a daily tool.
13. Kubernetes II — services, ingress, configmaps and secrets, liveness
    and readiness probes, scaling, debugging pods that will not start.
14. Kubernetes III — rollouts and rollbacks, resource requests and
    limits; back half: packaging the app as a Helm chart.
15. Stitch and capstone — the full path from git push to running pod,
    a monitoring demo (Prometheus and Grafana, instructor-driven), and
    each student deploying the app unaided.

**The application.** A small web API plus one backing service, so there is
something real to configure: environment variables, a connection string, a
secret, and service-to-service traffic. The app is given to students
pre-written; they do not write application code. Instructor pending: language, framework and backing service are open and
listed under Open questions below.

**Kubernetes environment.** A local single-node cluster per student,
either kind or minikube. Instructor's call: kind, because it starts faster
and uses less RAM than minikube with a VM driver, and the Docker block on
days 7-9 already establishes the one dependency kind needs.

**Homework.** Every day ends with one short assigned task that repeats the
day's commands on a slightly different example. Homework is reviewed in
the next day's 15-minute recap, not graded.

## Risks and the levers against them

- **B's known trade-off.** The end-to-end pipeline, which is the point of
  the course, lives on day 15. If earlier days slip, the payoff is what
  gets cut. Lever: days 3 and 9 are the compressible ones; if the batch is
  behind by day 11, day 3's systemd material and day 9's Compose depth get
  trimmed rather than day 15.
- **Four extras do not fit.** The instructor asked for deeper Kubernetes,
  Helm, monitoring, and a capstone with buffer. In 45 hours with absolute
  beginners, those total roughly 19 days of material. Under B: Kubernetes
  gets 3 days, Helm gets half a day folded into day 14, monitoring is a
  demo on day 15 rather than a lab, and the capstone shares day 15. There
  is no separate buffer day; slack lives inside the compressible days
  named above. This is the honest consequence of the box, and the
  instructor should confirm it rather than discover it on day 12.
- **Local Kubernetes on weak laptops.** Resolved: students whose laptops
  can run kind do so locally; the rest get a namespace on a shared cluster
  on the instructor's server. Manifests from day 12 onward are written
  namespaced so the same YAML works either way, and the ingress lab uses
  host-based routing per student on the shared cluster.
- **Day 1-2 setup drag.** Largely resolved by teaching Linux on the
  server over SSH, so no laptop installs are needed until the Docker
  block on day 7.
- **Image pulls stalling the room.** 10-15 people in one room pulling base
  images and Postgres simultaneously on day 7 will choke shared wifi. A
  registry mirror on the VPS does not help, since those bytes cross the
  same link. Levers that do work: students pull the day's images at home
  the night before, or one machine pulls and the rest load from a
  docker save tarball passed around on a USB stick.
- **CPU contention on the VPS.** 4 vCPU against 15 students running apt
  install at the same moment is the pinch point, and Hostinger throttles
  sustained load. Lever: bake the packages into the container image
  beforehand, so the live exercise installs one small package rather than
  fifteen students pulling a toolchain at once.

## What is left to the builder

- The exact lab script, command sequence, and three named breakages for
  each of the 15 days.
- The homework task per day.
- The repository layout for course materials and the student starter app.
- The pre-day-1 setup instructions per operating system.

## Settled during review (instructor's call, correctable)

These came up in the builder review and are decided here so they do not
block planning. Any of them can be overridden.

- **No pre-day-1 setup clinic.** Day 1 is today, so there is no before.
  Day 1 absorbs setup in its first 45 minutes instead of the usual concept
  slot, and day 1's own content shrinks to shell, paths, and files. This
  is the cost of starting today and it is accepted.
- **The Linux environment is the instructor's server, by SSH.** One LXD
  container per student on the VPS, not a bare user account on the host.
  A beginner learning sudo will break something; in a container it is
  destroyed and relaunched in seconds, and the blast radius is one student
  rather than the whole batch. 15 containers at roughly 1 GB each fits
  16 GB with the shared cluster still to come. This removes the WSL2-versus-VM-versus-macOS
  problem completely: students need only an SSH client, which both macOS
  and Windows Terminal already have, and nothing has to be installed on a
  laptop to start. It also answers day 3's remote box, because the remote
  box is where they have been working all along. Day 1 can fall back to
  each student's own terminal (Terminal on macOS, Git Bash on Windows) for
  shell navigation and file basics if server accounts are not ready in
  time; everything from day 2 onward (sudo, packages, systemd, journald)
  needs the server.
- **GitHub setup.** A free organisation for the batch. Student repos are
  public, so GitHub Actions minutes are unlimited. Images go to GitHub
  Container Registry, not Docker Hub: no second signup, and no shared-IP
  pull rate limits when the whole room pulls at once. Accounts and
  two-factor enrolment happen in the setup clinic, not on day 5.
- **Day 6 pull requests.** Students review each other's pull requests
  inside the batch organisation, paired up. Reviewing your own pull
  request teaches nothing.
- **Day 15 assessment.** The same application they have worked with, but
  cloned fresh and with one changed requirement (a different port, an
  extra environment variable, scaled to three replicas) so it cannot be
  done from memory alone. No certificate, no grading; the deliverable is a
  running deployment they can show.
- **Between sessions.** A group chat for the batch is assumed. Regardless,
  each day ships an "if you see this error, do this" sheet and
  environment-reset instructions, so a student who breaks things at home
  can get back to a known-good state before the next session. Built
  whether or not sessions are recorded.
