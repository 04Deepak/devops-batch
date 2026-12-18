# Day 15 Session: Stitch, monitoring and capstone

**Student handout:** `capstone.md`. **Your demo script:** `monitoring-demo.md`.

Today has one job: every student deploys the thing they built, unaided, and
sees that they can. Protect the 75 minutes. Everything else gives way.

---

## Before the room arrives

- [ ] Every student needs a **published image** and the **commit hash**.
      Check at the door, again. A student without one cannot start.
- [ ] Decide and announce the namespace naming, e.g. `final-student01`.
- [ ] **Install the monitoring stack on your cluster the night before**, not
      in front of the room. It pulls several hundred megabytes and takes
      minutes. `monitoring-demo.md` has the verified command.
- [ ] Have the projector ready for the monitoring demo and for the stitch
      diagram.
- [ ] Decide what you will cut if the capstone runs long. In order: the
      stretch, then the monitoring demo down to ten minutes, then
      requirement 2 of the capstone. **Never cut the capstone itself.**

---

## 20 min: The stitch

One diagram, drawn live, left on the board for the whole day. Ask the room to
supply each arrow; do not narrate it yourself. The point is that they can
already tell you the whole thing.

```
  your laptop
     |  git push                                  (day 5, 6)
     v
  GitHub repository
     |  on push: run the tests                    (day 10)
     |  on merge to main: build the image         (day 11)
     v
  GHCR, tagged with the commit hash               (day 11)
     |  the cluster pulls it
     v
  Deployment -> ReplicaSet -> Pod                 (day 12)
     |  Service gives it a stable name            (day 13)
     |  ConfigMap and Secret give it settings     (day 13)
     |  probes decide when it gets traffic        (day 13)
     |  Ingress lets the outside in               (day 13)
     v
  someone's browser
```

Then ask three questions and let them answer:

- Where does the commit hash first appear, and where does it end up?
  (Day 11's tag, day 12's image line. It is the same string, and that is the
  whole idea of a traceable release.)
- Which arrow protects you when the new version is broken?
  (The probes. Day 13's readiness probe, day 14's rolling update.)
- Which step is the one you cannot undo?
  (None of them. `rollout undo`, `helm rollback`, `git revert`. Say this
  plainly: almost nothing in this course is irreversible, and that is why
  the practices exist.)

Close the stitch with the honest list of what is **not** on the board, so
nobody leaves thinking the picture is complete: persistent storage for the
database, a real domain and TLS, more than one node, resource planning,
log aggregation, secrets that are actually secret, and deploying to the
cluster from the pipeline instead of by hand.

---

## 75 min: Capstone

Hand out `capstone.md`. Say the three requirements out loud once, then stop
talking.

Your job for 75 minutes is to **not help**. Specifically:

- When asked a question, ask which of the eight steps in their own "If you
  get stuck" list they have run. Usually the answer is none.
- When they have run them, ask what the output said, not what they think is
  wrong.
- Give the smallest nudge that unblocks: a command to run, not an answer.

### The answer key

Students may use the manifests or the chart. The chart path is below; the
manifest path is the same edits in `manifests/` instead of
`chart/templates/`.

**Stage 1, clone and namespace (expect 5 to 10 minutes).**

```bash
git clone git@github.com:YOUR-ORG/notes-app.git final
cd final
kubectl create namespace final-student01
```

A student still here at 15 minutes has an SSH or clone problem, not a
Kubernetes problem. Day 5's SSH key is the usual cause, because this is a
fresh directory and sometimes a different machine.

**Stage 2, the port (expect 20 to 35 minutes — this is the real work).**

The port appears in **four** structural places plus the ConfigMap:

- `containerPort:` in the Deployment
- `livenessProbe.httpGet.port`
- `readinessProbe.httpGet.port`
- `targetPort:` in the Service
- and `PORT` in the ConfigMap, which they already have

In the chart, all five become `{{ .Values.config.port }}`, which is the
insight: one value, five references.

A student who changes only the ConfigMap gets a Pod that is `Running` and
never `Ready`, with `describe` saying the readiness probe failed with a
connection refused. That is the correct failure and they should be left to
read it.

A student still on the port at 45 minutes gets one question: "how many
places is a port number written down in your files?" Nothing more.

**Stage 3, the extra setting (expect 5 to 10 minutes).**

A key in the ConfigMap, and a `valueFrom: configMapKeyRef:` block in the
Deployment. They did exactly this on day 13 for `PORT`; the work is
recognising that.

**Stage 4, three replicas (expect 2 minutes).**

`replicaCount: 3`, or `replicas: 3`. This is deliberately the easy one, so
the day ends on something that works first time.

**Stage 5, install and verify (expect 10 to 15 minutes).**

```bash
helm install final ./chart -n final-student01 --set image.tag=HASH --set postgres.password=something --set config.port=9090 --set replicaCount=3 --set ingress.host=final-student01.notes.local
```

Verified end to end on a real cluster: three app Pods Ready, the Service
answering `{"status":"ok"}` on the changed port, and `BATCH_NAME` present in
the container's environment.

Total: 42 to 72 minutes. The port stage is the variable one, and it is where
you watch for a student who is stuck rather than slow. **Stuck looks like
re-applying the same thing twice without reading anything in between.**

### A real collision to expect

On a shared cluster, two Ingresses with the same host and path are **refused
outright**:

```
Error: INSTALLATION FAILED: admission webhook "validate.nginx.ingress.kubernetes.io" denied the request: host "student01.notes.local" and path "/" is already defined in ingress helm-test2/notes
```

This happened to me while building today's lab. If students install into a
new namespace while keeping the default hostname from their chart, they will
hit it. The message names the conflicting Ingress, so it is a good failure,
but tell them at the start to use a new hostname with the new namespace.

---

## The two-minute finish, before the monitoring demo

Requirement 3 is three replicas, and until now "three replicas" has been a
number in a column. Make it something they can see. On any finished machine,
open the application in a browser and refresh half a dozen times while the
room watches the `served by` line.

Verified on a three-replica deployment: twelve requests through the Service
landed 8, 3 and 1 across the three Pods. Say that number out loud, because
the lesson is in the unevenness:

- A Service picks a Pod per connection, at random. It is not a tidy rotation,
  so refreshing can show the same Pod twice and then jump. A student who
  refreshes three times, sees one name, and concludes their replicas are
  broken has made a reasonable mistake.
- All three show the same notes, because all three talk to one database. The
  three-replicas-three-databases trap from day 12 is now visibly fixed, and
  this is the moment to point back at it.
- Put `kubectl -n THEIRNAMESPACE get pods` on screen beside the browser so the
  name in the page matches a row in the listing. That is the fortnight in one
  screenshot, and it is worth telling them to take one.

---

## 25 min: Monitoring demo

Follow `monitoring-demo.md`. Watch only, no laptops open. Say that at the
start or you will lose half of them to their own screens.

The one sentence this demo exists for: **you have been finding out that
something is broken by looking at it. That does not scale past one
application and one person.**

---

## 20 min: Close

### What they can now do

Read it back as a list, because they will undervalue it:

- work in a terminal on a Linux machine, with permissions and services
- diagnose a network problem in a fixed order instead of by guessing
- use Git and GitHub the way a team does, including undoing things
- build an image, make it small, and publish it
- run a multi-container application locally
- have a robot test and build on every push
- deploy to Kubernetes, expose it, configure it, and roll it back
- package all of that so someone else can install it with one command

### What to learn next, in order

1. **Persistent storage.** PersistentVolumeClaims. The gap they already know
   about, from day 13.
2. **Deploying from the pipeline.** Today they deployed by hand. The next
   step is the pipeline doing it, which is where GitOps and ArgoCD live. Say
   the words so they recognise them later.
3. **One cloud provider.** Any one. A managed cluster, a managed database,
   and a real domain with TLS.
4. **Terraform**, once they have clicked enough things in a console to
   resent it. Not before.

Say plainly which of those four is most likely to get them hired, and that
the answer depends on the jobs they are applying for, so they should go read
ten job adverts tonight and let those pick.

### Last thing

Their repository is the artefact. It has a history, a pipeline, an image, a
chart, and manifests, all written by them over fifteen days. Tell them to
write a README with a screenshot before they forget how it works, because in
three weeks they will not remember, and it is the thing they will show
people.
