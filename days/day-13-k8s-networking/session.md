# Day 13 Session: Services, configuration and probes

**Student handout:** `lab.md` in this directory.

Two things to get across today, and the rest is vocabulary:

1. **A Service is a stable name for things that keep being replaced**, and
   `get endpoints` is how you know it found them.
2. **Readiness is the answer to day 9's problem.** The whole course has been
   walking towards this.

---

## Before the room arrives

- [ ] **An Ingress controller must be installed**, or Part 7 does nothing.
      Verified against ingress-nginx v1.11.3 on k3s and on kind. On kind it
      needs the cluster created with day 12's `kind-config.yaml`; each
      student then installs it themselves in Part 7. On the shared cluster
      you install it once for everybody.
- [ ] **Know the address students must put in `/etc/hosts`**, and write it on
      the board. This is the step most likely to strand the room. On kind it
      is always `127.0.0.1`; on the shared cluster it is that cluster's
      address. Windows students edit two files, and the lab says which.
- [ ] Decide whether students edit their own `/etc/hosts` at all; it needs
      administrator rights on their laptop. If that is a problem, they can
      reach the Service with `port-forward` and skip Part 7's `curl`.
- [ ] Everything else today was verified end to end on a real cluster:
      the Services, their endpoints, the ConfigMap and Secret wiring, both
      probes, the Ingress routing by hostname, and a note surviving the
      deletion of the application Pod.

---

## 15 min: Recap

Homework was three replicas, five notes, read back three times. Ask what they
got. You want "different answers each time", and ideally some frustration.

Then pay it off immediately, on the projector:

```bash
for p in $(kubectl -n batch-student01 get pods -l app=notes -o name); do
  echo -n "$p: "
  kubectl -n batch-student01 exec "$p" -c db -- psql -U notes -d notes -tAc "SELECT count(*) FROM notes;"
done
```

Three Pods, three different counts. The database was in the Pod, so copying
the Pod copied the database. Today fixes it.

---

## 45 min: Concept and live demo

**Start with the problem, which they met yesterday.** Delete a Pod and show
the replacement has a different name and a different address. Then ask the
question that makes a Service inevitable: what address would you put in a
configuration file? There is no answer. That is why Services exist.

Draw it on the board and leave it up:

```
   Service "notes"  ---selects by label--->  Pods with app=notes
   (stable name)                             (replaced constantly)
```

Then the single most useful command of the day:

```bash
kubectl -n batch-student01 get endpoints
```

```
NAME    ENDPOINTS         AGE
db      10.42.0.21:5432   36s
notes   10.42.0.20:8080   36s
```

Say it plainly: a Service with the wrong selector exists, has an address,
answers DNS, and goes nowhere. It looks completely healthy. `get endpoints`
is the only quick way to tell, and it belongs on their day 4 card as question
2a.

**Then the probes**, taught as two questions rather than two names:

- Liveness: is this wedged and in need of a restart?
- Readiness: should it be sent traffic right now?

Connect readiness to day 9 explicitly, because this is the arc the whole
course has been building: on day 9 the app crashed because Postgres was not
ready and they fixed it with a Compose healthcheck. Yesterday Kubernetes
papered over the same problem by restarting the crashed container. Today they
tell it in advance, and a slow start stops being an outage instead of being
survived.

Keep ConfigMap and Secret short, and be honest about the Secret:

```bash
kubectl -n batch-student01 get secret notes-secret -o jsonpath='{.data.POSTGRES_PASSWORD}' | base64 -d
```

The password, in plain text, in one command. Say that a Secret is base64, not
encryption, and that what it buys you is the value being out of the
Deployment and out of git, not being hidden.

---

## 75 min: Student lab

`lab.md`, Part 1 to Part 9. This is the longest lab of the course; protect
Parts 4 to 6.

Pace markers:

- 15 min in, ConfigMap and Secret applied, and the base64 trick seen.
- 40 min in, `postgres.yaml` and `service.yaml` applied, both Services with
  endpoints.
- 55 min in, Part 6, watching `0/1` become `1/1`.
- 65 min in, the Ingress, which is where the room will spread out most.
- If time runs short, cut Part 7's `/etc/hosts` work and demonstrate it
  yourself. Do not cut Part 8.

Watch for:

- Labels that do not match. It will be the commonest failure and it produces
  no error at all.
- `port` versus `targetPort` the wrong way round. The handout makes them
  differ on purpose so they have to think.
- Students applying the Deployment before the ConfigMap exists. The error
  names the missing object.
- Anyone committing `manifests/secret.yaml`. Check **Files changed**
  yourself on the pull requests.
- `/etc/hosts` needing `sudo` on their own laptop, and a student who cannot.
  Have the `port-forward` fallback ready.

Fast third: the stretch task, where changing a ConfigMap does nothing until
a rollout restart. The argument about how you would guarantee a config change
is applied is a genuinely open one; let them have it.

---

## 25 min: Breakage clinic

All three were reproduced on a real cluster; the output below is what you
will see.

### Breakage 1: the Service that goes nowhere

```bash
kubectl -n batch-student01 patch svc notes -p '{"spec":{"selector":{"app":"note"}}}'
```

One letter. Then:

```bash
kubectl -n batch-student01 get svc
```

Perfectly healthy. An address, a port, no complaint. Then:

```bash
kubectl -n batch-student01 get endpoints notes
```

```
NAME    ENDPOINTS   AGE
notes   <none>      110s
```

`<none>`. Then `curl` through the Service and watch it fail with nothing
useful to say.

Make the lesson explicit: **nothing is broken anywhere that reports being
broken.** The Deployment is fine, the Pod is fine and `Running`, the Service
exists. The only place the problem is visible is `get endpoints`.

Then the diagnosis rule: compare the Service's `spec.selector` with the
Pod's labels, which you get from
`kubectl -n batch-student01 get pods --show-labels`.

### Breakage 2: the key that does not exist

```bash
kubectl -n batch-student01 get pods
```

```
NAME                     READY   STATUS                       RESTARTS   AGE
notes-7c59fc54dc-7x67r   0/1     CreateContainerConfigError   0          20s
```

A status they have not seen. Ask which command explains it. This one is the
cluster failing, not the program, so it is `describe`:

```
Warning  Failed  8s (x3 over 20s)  kubelet  Error: couldn't find key POSTGRES_PASSWD in Secret batch-student01/notes-secret
```

A complete diagnosis in one line: which key, which Secret, which namespace.

Note what `logs` gives you here: nothing, because the container never
started. Reinforce the split: `describe` for the cluster, `logs` for the
program, and a container that never ran has no logs to give.

### Breakage 3: Running, but never Ready

The most important one. Point the readiness probe at a path that does not
exist:

```bash
kubectl -n batch-student01 get pods -l app=notes
```

```
NAME                     READY   STATUS    RESTARTS   AGE
notes-668fffdb9d-9zsvl   1/1     Running   0          83s
notes-7db569bb68-7ffms   0/1     Running   0          25s
```

Two Pods. Ask the room to read them. The new one is `0/1`: running, not
ready, and it will stay that way forever. The old one is still `1/1`.

```bash
kubectl -n batch-student01 get endpoints notes
```

```
NAME    ENDPOINTS         AGE
notes   10.42.0.25:8080   2m19s
```

**One endpoint: the old Pod.** The broken version is getting no traffic.

```bash
kubectl -n batch-student01 describe pod -l app=notes
```

```
Warning  Unhealthy  1s (x13 over 23s)  kubelet  Readiness probe failed: HTTP probe failed with statuscode: 404
```

Then ask the question that makes this the best five minutes of the day: what
just happened to your users?

**Nothing.** A broken version was deployed and nobody noticed, because
Kubernetes would not put it into service and would not take the working one
out. The readiness probe they wrote ten minutes ago is what made that true.

Say the inverse too, because it is the trap: a readiness probe that always
passes, or no probe at all, means a broken version is sent traffic
immediately. The probe is not paperwork.

This is also tomorrow's lesson arriving early: a rollout that never completes
looks exactly like this, and tomorrow it has a name and a command.

---

## 20 min: Homework brief and questions

Five items. Question 3 has the detail worth finding alone: when the new Pod
never becomes ready, the old one keeps serving. Ask them to write down what
that means for a broken deployment, and tell them tomorrow starts there.

Point forward: tomorrow they stop writing seven files by hand. The same
system becomes one installable package, and they learn to undo a bad release
with one command.
