# Day 14 Session: Rollouts, limits and Helm

**Student handout:** `lab.md` in this directory.

Two halves, and they are different kinds of lesson. The first is about
**confidence**: you can put a bad release back in one command, and a broken
one does not reach users anyway. The second is about **tedium**: seven files
with the same four values in them is a problem, and a chart is the answer.

---

## Before the room arrives

- [ ] **Helm must be installed.** Tell them at the end of day 13, or lose
      twenty minutes. `brew install helm` on a Mac;
      on Windows the `curl` commands in the lab's Part 4, inside WSL and not
      `winget`. Verified against **v3.16.3**, and the chart steps against
      **v4.3.3**.
- [ ] Have **two image tags** per student, or nobody can see a rollout.
      The simplest route is a trivial commit to `main` last night, which
      day 11's workflow turns into a second tag for free. Check at the door
      that everyone has two hashes.
- [ ] Decide which namespace they install the chart into. The handout uses
      `helm-student01`, deliberately separate from the day 13 stack so both
      run at once and can be compared.
- [ ] Everything in this guide was verified against a real cluster and a real
      Helm: the chart renders, installs, upgrades, rolls back, and serves.
      So did the shortened `helm install` the handout prints.

---

## 15 min: Recap

Homework was the Service selector and the readiness probe. Ask question 3:
when the new Pod never became ready, what happened to the old one?

You want: it kept serving. Build on that immediately, because it is the whole
first half of today. Kubernetes was already protecting them yesterday; today
they learn the commands that make that protection usable.

---

## 45 min: Concept and live demo

### First half: rollouts

Change the image tag and apply, then:

```bash
kubectl -n batch-student01 rollout status deployment/notes
```

```
Waiting for deployment "notes" rollout to finish: 1 old replicas are pending termination...
deployment "notes" successfully rolled out
```

Read that line out loud. The old Pod is still running while the new one
starts. Kubernetes starts the new one, waits for **ready**, and only then
removes the old one. That is a rolling update, and the readiness probe they
wrote yesterday is what "ready" means.

Say the consequence plainly: a readiness probe that always passes turns a
rolling update into an outage, and nothing warns you.

Then break it live, with a tag that does not exist:

```
NAME                     READY   STATUS             RESTARTS   AGE
notes-668fffdb9d-9zsvl   1/1     Running            0          10m
notes-7494c4fdcb-r9vzj   0/1     ImagePullBackOff   0          25s
```

```
error: timed out waiting for the condition
```

Ask: is the application down? No. Stuck is not failed. Then:

```bash
kubectl -n batch-student01 rollout undo deployment/notes
```

```
deployment.apps/notes rolled back
```

Immediately add the warning, because this is where people get hurt: **`undo`
changed the cluster, not the file.** The next `kubectl apply` puts the broken
tag back. `undo` buys time; the fix is in the file.

### Second half: requests and limits

Keep this short and concrete. Requests are what the scheduler reserves;
limits are the ceiling. Over the memory limit the container is killed; over
the cpu limit it is throttled.

Say why it matters without requests: the scheduler believes a Pod needs
nothing, packs too much onto one node, and everything gets slow at once.
Without limits: one leaking container takes the node with it.

### Third: why a chart

Count their files on the board: namespace, ConfigMap, Secret, two
Deployments, two Services, Ingress. Then ask what they would do to run a
second copy for testing. Copy seven files and edit four values in each.

That is the argument. Do not sell Helm as packaging or templating; sell it as
not doing that.

Then type `helm template` before `helm install`, and say why in one line:
**you never install what you have not read.**

```bash
helm install notes ./chart -n helm-student01 --create-namespace --set image.tag=HASH --set postgres.password=pick-something
```

```
STATUS: deployed
REVISION: 1
```

Seven objects, one command. Point at `{{ .Release.Name }}` and explain that
the name is the installation's, not the file's, which is how two copies can
sit in one namespace without colliding.

Then the split that matters: non-secret and unchanging values live in
`values.yaml` and get committed; the image tag and the password go on the
command line, because one changes every release and the other is a password.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 9. The halves are independent: if the first runs
long, Parts 1 and 2 matter more than Part 3.

Pace markers:

- 20 min in, through Part 2, having seen a stuck rollout and undone it.
- 30 min in, resources added and applied.
- 50 min in, `chart/` written and `helm template` read.
- 65 min in, `helm install` done and Pods running.
- 70 min in, one upgrade and one rollback.

Watch for:

- Hand-copying seven manifests into templates and mistyping one `{{ }}`.
  Push them to `helm template` early and often; it catches everything.
- Leaving `namespace:` in a template. Helm fights it. The handout says so
  once; say it again.
- `DATABASE_URL` still pointing at `db` instead of `{{ .Release.Name }}-db`.
  This is the commonest real failure of the day, and it shows as the app
  crash-looping with a readable message in `logs`.
- `helm upgrade` without `--reuse-values`, which silently resets the
  password.
- Students who install over their day 13 namespace and get confused about
  which stack they are looking at.

Fast third: the stretch task, especially the second release alongside the
first. Working out why nothing collided is the best possible test of whether
they understood `{{ .Release.Name }}`.

---

## 25 min: Breakage clinic

All three were reproduced against a real cluster; this is real output.

### Breakage 1: the stuck rollout

Already demonstrated in the lecture. Re-run it quickly on the Helm release so
they see the two tools solving the same problem, then ask the question that
matters: **which tool do you reach for?**

The rule: if you installed it with Helm, change it with Helm.
`kubectl rollout undo` on a Helm-managed Deployment leaves Helm believing
something false, and the next `helm upgrade` quietly reverts your fix.

Then show `helm history` and make them read the `STATUS` column:

```
3  ... failed      ... Upgrade "notes" failed: ...
5  ... superseded  ... Upgrade complete
6  ... failed      ... Rollback "notes" failed: ...
```

Rolling back to a revision marked `failed` reapplies the thing that failed.
This caught me while building the lab; it will catch them.

### Breakage 2: OOMKilled

```bash
helm upgrade notes ./chart -n helm-student01 --reuse-values --set resources.requests.memory=16Mi --set resources.limits.memory=24Mi
```

```
NAME                     READY   STATUS             RESTARTS      AGE
notes-569969744c-gz757   1/1     Running            0             2m58s
notes-7488648676-6w69f   0/1     CrashLoopBackOff   4 (13s ago)   111s
```

`CrashLoopBackOff` again, which they met on day 12 meaning "the program
exited". Ask what `logs` will show. Let them find that it shows a normal
startup and nothing wrong, which is the point:

```bash
kubectl -n helm-student01 describe pod -l app=notes | grep -A2 "Last State"
```

```
    Last State:     Terminated
      Reason:       OOMKilled
      Exit Code:    137
```

**The program did not crash. Kubernetes killed it.** Exit code 137 and
`OOMKilled` are the signature, and no amount of reading application logs will
ever reveal it. Add it to the day 4 card: when a container dies with nothing
in its logs, check the last state.

There is a second lesson available if the room is quick. Try lowering only
the limit:

```
Error: UPGRADE FAILED: ... resources.requests: Invalid value: "64Mi": must be less than or equal to memory limit of 16Mi
```

Kubernetes refuses outright, because a request above its limit is
meaningless. That error is a free explanation of the difference between the
two, from the API itself.

### Breakage 3: the --set that did nothing

Ask someone to change the image tag with:

```bash
helm template notes ./chart --set imageTag=v9-does-not-exist | grep "image:"
```

```
          image: "ghcr.io/YOUR-ORG/notes-app:latest"
```

Unchanged. No error, no warning. Then:

```bash
helm template notes ./chart --set image.tag=v9-does-not-exist | grep "image:"
```

```
          image: "ghcr.io/YOUR-ORG/notes-app:v9-does-not-exist"
```

**Helm accepts any key you invent** and quietly creates an unused value.
`imageTag` is not `image.tag`, and nothing tells you.

Draw the general lesson, which is the point of the whole clinic and arguably
of the whole course: this failure is invisible in the cluster and obvious in
`helm template`. The habit is to render before you apply, every time. It
costs two seconds and it is the only way to see what you are actually about
to do.

---

## 20 min: Homework brief and questions

Five items, and item 5 matters for tomorrow: tomorrow they rebuild the whole
thing from nothing, and they get to choose between seven `kubectl apply`
commands and one `helm install`. Both need to work tonight.

Tell them what tomorrow is: an empty namespace to a running application, on
the clock, plus a look at how you would know whether it is healthy without
watching it.
