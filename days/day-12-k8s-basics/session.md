# Day 12 Session: Kubernetes

**Student handout:** `lab.md`. **Install guide:** `install.md`, given out on
day 11 to be done the night before.

The sentence this whole day exists to teach: **you do not start things, you
declare what should be true.** Everything else is vocabulary.

---

## Before the room arrives

- [ ] **Collect the commit hashes.** Ask for them at the door. A student
      without their image hash cannot start Part 3, and this is the one
      dependency in 15 days that cannot be worked around in the room.
- [ ] Check every student's package is **public**. A private package is
      `ImagePullBackOff`, and it is the clinic's first breakage rather than
      everyone's whole morning.
- [ ] Have the shared cluster ready with a namespace and kubeconfig per
      student who needs one, and know who they are before you start.
- [ ] The manifests were verified on k3s and on **kind v0.33.0 (Kubernetes
      v1.37) inside WSL**. Create a kind cluster yourself once before class.
- [ ] Check every student made their cluster **with `kind-config.yaml`**.
      Without it today works and day 13's Ingress does not.
- [ ] Windows students work in WSL for days 12 to 15. If one says `kind` or
      `helm` is "command not found", they installed it with `winget`.
- [ ] Decide your answer to "why not just use Compose?" before someone asks,
      because someone will, and it is a good question.

---

## 15 min: Recap

Homework was the published package and the commit hash. Check the hashes
first, then ask one student what `latest` tells you about what is running.
The answer is nothing.

Then open the day with the honest framing: for eleven days they have run one
container at a time, by hand, on one machine. Ask what happens at 3am when
the process dies and nobody is awake. That is what today is for.

---

## 45 min: Concept and live demo

Resist teaching the architecture diagram. They need four words and one idea.

**The idea, first and repeatedly:** with `docker run` you tell a machine to
start something. With Kubernetes you write down what should be true, and
something works continuously to make it so. Everything strange about today
follows from that.

**The four words**, introduced as you use them:

- **Node**: a machine that can run containers.
- **Pod**: a group of containers placed together, sharing a network. **A Pod
  is not a container.** Say this twice.
- **Deployment**: a standing instruction for how many Pods of a kind there
  should be.
- **Namespace**: a named area of the cluster, so your work and mine do not
  collide.

Then type, live:

```bash
kubectl get nodes
kubectl apply -f manifests/namespace.yaml
kubectl apply -f manifests/deployment.yaml
kubectl -n batch-student01 get pods
```

```
NAME                     READY   STATUS    RESTARTS      AGE
notes-7fd9dd5784-228mn   2/2     Running   1 (14s ago)   15s
```

**Stop on `RESTARTS 1`.** This is the best teaching moment of the day and it
happens by itself. Ask the room why it restarted once. Lead them back to day
9: the app started, Postgres was not ready, it died. On day 9 that broke the
stack until they added a healthcheck. Here it repaired itself while they were
reading the output.

Say what that is worth and what it is not: Kubernetes restarting a crashed
program is a safety net, not a design. Tomorrow they learn to tell it what
"working" means rather than letting it find out by crashing.

Then demonstrate the thing that makes the idea concrete:

```bash
kubectl -n batch-student01 delete pod -l app=notes
kubectl -n batch-student01 get pods
```

A new Pod, with a new name, immediately. Say: you cannot delete it. The file
says one Pod, so there is one Pod. **Change the file, not the cluster.**

Finally, the two-containers-in-one-Pod point, which is the lab's first
surprise. On day 9 `localhost` was wrong and the service name was right.
Today `localhost` is right, because both containers are in one Pod and share
a network. The rule did not change; the box did.

Be explicit that a database in the application's Pod is a teaching shortcut
and tomorrow undoes it.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 8.

Pace markers:

- 15 min in, namespace applied, everyone looking at their own empty corner.
- 40 min in, Deployment applied and a Pod `Running`.
- 55 min in, through Part 5, having used `describe` and `logs` on purpose.
- 65 min in, `port-forward` working and `/health` answering.

Watch for:

- **Forgetting `-n`.** They will see `No resources found in default
  namespace.` perhaps thirty times. Say at the start that it is not an error
  and does not mean their work is gone.
- Typing the Pod's random name from memory. Teach `-l app=notes` early.
- `describe` when they want `logs`. This is the single biggest time sink in
  Kubernetes for beginners: `describe` says why the **cluster** is unhappy,
  `logs` says why the **program** is unhappy. Put both on the board.
- A Pod with two containers and a `kubectl logs` that refuses without `-c`.
  The error message names both containers, which is friendlier than most.
- Students who apply the Deployment before the Namespace. The error says
  exactly what is wrong.

Fast third: the stretch task, three replicas, and the question about which
database their note went into.

---

## 25 min: Breakage clinic

### Breakage 1: ImagePullBackOff

Change one character of the image tag and apply:

```bash
kubectl -n batch-student01 get pods
```

```
NAME                     READY   STATUS             RESTARTS   AGE
notes-6cb7c7445-6mwrn    1/2     ImagePullBackOff   0          19s
```

Ask which command answers "why". It is `describe`, because this is the
cluster failing, not the program.

```bash
kubectl -n batch-student01 describe pod -l app=notes
```

```
  Warning  Failed  1s (x2 over 17s)  kubelet  Failed to pull image "ghcr.io/example/notes-app:no-such-tag": failed to resolve reference: failed to authorize: ... 403 Forbidden
```

Two things to draw out. The message names the exact image it tried, so a
typo is visible immediately. And a **403** on a tag that does not exist looks
identical to a 403 on a private package, which is why day 11 told them to
make it public.

Note also that the old Pod is still `Running` beside the broken one.
Kubernetes did not take the working version away to make room for a broken
one. Tomorrow that behaviour has a name.

### Breakage 2: CrashLoopBackOff

Remove `DATABASE_URL` from the app container and apply:

```
NAME                     READY   STATUS   RESTARTS      AGE
notes-7db7574b87-jskb5   1/2     Error    3 (38s ago)   55s
```

`RESTARTS` climbing. Run `describe` first, deliberately, and let the room see
that it says the container keeps failing but not why. Then:

```bash
kubectl -n batch-student01 logs -l app=notes -c app
```

```
startup failed: DATABASE_URL is not set. This app needs a Postgres connection string, for example postgresql://notes:secret@localhost:5432/notes
```

Point at that sentence and say where it came from: `app.py`, which they read
on day 5, written to fail with a readable message instead of a stack trace.
Eleven days later that decision is what makes a cluster failure take ten
seconds to diagnose.

The rule, again: **`describe` for the cluster, `logs` for the program.**

### Breakage 3: it is all gone

```bash
kubectl get pods
```

```
No resources found in default namespace.
```

Let someone panic for a second, then add `-n batch-student01` and watch it
all come back. Nothing was lost; they were looking in the wrong place.

Then the version of this that actually costs money, and say it plainly: on a
shared cluster, a `kubectl delete` without `-n` runs against whatever
namespace your context points at, which may be somebody else's. The habit of
writing `-n` on every single command is not pedantry, and `namespace:` in
every file is why their manifests are safe to apply anywhere.

---

## 20 min: Homework brief and questions

Five items, and question 5 is tomorrow's lesson planted tonight: with three
replicas, POST five notes and read them back three times. They will get
different answers each time.

Do not explain why. Let them arrive confused; the explanation lands far
harder tomorrow when they have already seen it.

Point forward: tomorrow the database moves out of the Pod, the application
gets a stable address, and they tell Kubernetes what "working" means instead
of letting it find out by crashing.
