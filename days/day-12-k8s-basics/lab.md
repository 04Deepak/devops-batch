# Day 12 Lab: Kubernetes

For eleven days you have been running one container at a time, by hand, on
one machine. Today you hand that job to something whose entire purpose is
keeping it running when you are not watching.

You need two things from yesterday: your cluster working (`install.md`) and
**your image's commit-hash tag**. If you do not have the hash, get it now
from your repository's Packages page.

---

## Part 1: What you are talking to

```bash
kubectl get nodes
```

```
NAME                  STATUS   ROLES           AGE   VERSION
batch-control-plane   Ready    control-plane   45s   v1.31.2
```

A **node** is a machine that can run containers. You have one. A real cluster
has many, and nothing you write today would change.

You do not start containers on a node. You tell the cluster what you want,
and it decides where to put it. That is the whole difference from
`docker run`, and it is the reason for every piece of extra machinery today.

```bash
kubectl get pods -A
```

Kubernetes is itself running as pods, in a namespace called `kube-system`.
`-A` means all namespaces. Leave those alone.

---

## Part 2: Your own corner

A **namespace** is a named area of the cluster. Yours keeps your work apart
from everyone else's, which matters on the shared cluster and is a good habit
on your own.

```bash
mkdir -p ~/notes-app/manifests
cd ~/notes-app
git switch main
git pull
git switch -c add-manifests
nano manifests/namespace.yaml
```

```yaml
apiVersion: v1
kind: Namespace
metadata:
  name: batch-student01
```

Use your own name instead of `student01`, and use the same one everywhere
today.

```bash
kubectl apply -f manifests/namespace.yaml
```

```
namespace/batch-student01 created
```

```bash
kubectl get namespaces
```

Every object in Kubernetes is described by a file like that:
`apiVersion`, `kind`, `metadata`, and usually `spec`. You will write four
more of them today and tomorrow, and they all have those four parts.

---

## Part 3: A Deployment

```bash
nano manifests/deployment.yaml
```

Replace both `batch-student01` and the image with your own:

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: notes
  namespace: batch-student01
  labels:
    app: notes
spec:
  replicas: 1
  selector:
    matchLabels:
      app: notes
  template:
    metadata:
      labels:
        app: notes
    spec:
      containers:
        - name: app
          image: ghcr.io/YOUR-ORG/notes-app:YOUR-COMMIT-HASH
          ports:
            - containerPort: 8080
          env:
            - name: DATABASE_URL
              value: postgresql://notes:dev@localhost:5432/notes
            - name: PORT
              value: "8080"

        - name: db
          image: postgres:16
          env:
            - name: POSTGRES_USER
              value: notes
            - name: POSTGRES_PASSWORD
              value: dev
            - name: POSTGRES_DB
              value: notes
```

Before you apply it, notice three things.

**One: two containers, one Pod.** A **Pod** is not a container. It is a group
of containers that are always placed together and share a network. That is
why `DATABASE_URL` says `localhost` today: inside one Pod, `localhost` really
is the other container.

On day 9 `localhost` was the wrong answer and the service name was right.
Today `localhost` is right. The rule has not changed; what changed is what is
in the box.

**A database does not belong in the same Pod as the application.** Today it is
there to keep the lab to one new idea. Tomorrow you separate them properly.

**Two: `namespace:` on every object.** Write it in the file, do not rely on
your current context. Then the same file works on your cluster and on the
shared one.

**Three: labels and the selector.** `metadata.labels` is a sticky note on the
object. `spec.selector.matchLabels` is how the Deployment knows which Pods are
its own. They have to match. Tomorrow a Service uses the same mechanism and
getting it wrong is tomorrow's first breakage.

Apply it:

```bash
kubectl apply -f manifests/deployment.yaml
```

```
deployment.apps/notes created
```

---

## Part 4: Watching it come up

```bash
kubectl -n batch-student01 get pods
```

```
NAME                     READY   STATUS    RESTARTS      AGE
notes-7fd9dd5784-228mn   2/2     Running   1 (14s ago)   15s
```

Read every column, because this line is where you will live for the next four
days.

- The name has two random pieces on the end. You did not choose it, and it
  changes every time the Pod is replaced. Never type it from memory; copy it.
- `READY 2/2` means both containers in the Pod are up. `1/2` means one is
  not.
- `RESTARTS 1` is worth stopping on. Your app container started, found
  Postgres not ready, and died, exactly as on day 9. Kubernetes restarted it,
  and the second time it worked.

That is the thing Compose did not do for you. On day 9 you had to add a
healthcheck or the stack stayed broken. Here it repaired itself while you
were reading. Tomorrow you will learn to tell Kubernetes what "working"
means, instead of letting it find out by crashing.

```bash
kubectl -n batch-student01 get deployments
```

```
NAME    READY   UP-TO-DATE   AVAILABLE   AGE
notes   1/1     1            1           15s
```

```bash
kubectl -n batch-student01 get all
```

```
NAME                         READY   STATUS    RESTARTS      AGE
pod/notes-7fd9dd5784-228mn   2/2     Running   1 (14s ago)   15s

NAME                    READY   UP-TO-DATE   AVAILABLE   AGE
deployment.apps/notes   1/1     1            1           15s

NAME                               DESIRED   CURRENT   READY   AGE
replicaset.apps/notes-7fd9dd5784   1         1         1       15s
```

Three objects from one file. You wrote a Deployment; it made a ReplicaSet,
which made a Pod. You will almost never touch the ReplicaSet, but knowing it
is there explains the Pod's name.

---

## Part 5: The four commands

These four answer almost every question you will have for the rest of the
course. Learn them today.

**What is there:**

```bash
kubectl -n batch-student01 get pods
```

**Why is it like that:**

```bash
kubectl -n batch-student01 describe pod notes-7fd9dd5784-228mn
```

Long output. The part you want is at the bottom, under `Events:`, which is a
diary of what the cluster tried to do:

```
Events:
  Type    Reason     Age   From               Message
  ----    ------     ----  ----               -------
  Normal  Scheduled  15s   default-scheduler  Successfully assigned batch-student01/notes-7fd9dd5784-228mn to batch-control-plane
  Normal  Pulled     16s   kubelet            Container image "postgres:16" already present on machine
  Normal  Created    16s   kubelet            Created container db
  Normal  Started    16s   kubelet            Started container db
```

**What did the program say:**

```bash
kubectl -n batch-student01 logs -l app=notes -c app
```

```
 * Running on http://127.0.0.1:8080
 * Running on http://10.42.0.5:8080
Press CTRL+C to quit
```

`-l app=notes` selects by label, so you do not have to type the Pod's random
name. `-c app` picks which container, which you need whenever a Pod has more
than one. Add `-f` to follow, like day 3 and day 7.

**Let me in:**

```bash
kubectl -n batch-student01 exec -it deploy/notes -c app -- sh
```

Day 7's `docker exec`, for a cluster. Day 1's commands still work in there.
`exit` to leave.

Use `describe` for why the cluster is unhappy, and `logs` for why your program
is unhappy. Choosing the wrong one of those two wastes more beginner time
than anything else in Kubernetes.

---

## Part 6: Prove it is actually serving

There is no `-p 8080:8080` here. Nothing is published outside the cluster
yet; that is tomorrow. For now, reach it from inside:

```bash
kubectl -n batch-student01 port-forward deploy/notes 8080:8080
```

Leave that running, and in another terminal:

```bash
curl http://localhost:8080/health
```

```
{"status":"ok"}
```

```bash
curl -X POST http://localhost:8080/notes -H "Content-Type: application/json" -d '{"text":"running on kubernetes"}'
curl http://localhost:8080/notes
```

Your application, built by a robot on day 11, published to a registry, pulled
by a cluster, and answering. Ctrl+C the port-forward when you are done.

`port-forward` is a debugging tool, not a way to run anything. It stops when
you close your terminal.

---

## Part 7: What a Deployment is actually for

Delete the Pod:

```bash
kubectl -n batch-student01 delete pod -l app=notes
kubectl -n batch-student01 get pods
```

```
NAME                     READY   STATUS              RESTARTS   AGE
notes-7fd9dd5784-9xk2p   0/2     ContainerCreating   0          2s
```

A new one, with a new name, already starting. If you were slow typing you
may see it `Running` already, which is the same thing a few seconds later. You cannot delete it; the
Deployment's job is to make reality match the file, and the file says one
Pod.

That is the idea behind all of this. You do not start and stop things. You
declare what should be true, and the cluster works continuously to make it
so.

Scale up:

```bash
kubectl -n batch-student01 scale deployment/notes --replicas=3
kubectl -n batch-student01 get pods
```

Three Pods. Then put the file back in charge:

```bash
kubectl apply -f manifests/deployment.yaml
kubectl -n batch-student01 get pods
```

Back to one, because the file says `replicas: 1`. Anything you do with a
command is undone by the next `apply`. **The file is the truth.** Change the
file, not the cluster.

---

## Part 8: Commit it

```bash
git add manifests/
git commit -m "Add namespace and deployment manifests"
git push -u origin add-manifests
```

Pull request, review, merge, pull.

---

## Stretch task

Scale to three replicas **in the file**, apply it, and watch.

1. Change `replicas: 1` to `replicas: 3` in `manifests/deployment.yaml`.
2. Apply, and run `kubectl -n YOURNS get pods` straight away.
3. Then POST a note through `port-forward`, and read the notes back several
   times.

Now the question, and it is a real one: you have three applications and three
databases, because the database is inside the Pod. Which database did your
note go into? Read the notes back a few times and see.

That is the strongest possible argument for tomorrow's lesson.

---

## Catch-up block

Missed today? This leaves you where day 13 starts.

```bash
cd ~/notes-app
git switch main
git pull
kubectl apply -f manifests/namespace.yaml
kubectl apply -f manifests/deployment.yaml
kubectl -n batch-student01 get pods
```

If `manifests/` is not on `main`, type both files from Part 2 and Part 3,
using your own namespace and your own image hash. Then:

```bash
kubectl -n batch-student01 port-forward deploy/notes 8080:8080
```

and in another terminal `curl http://localhost:8080/health`. You want
`{"status":"ok"}`.

---

## Reset block

```bash
kubectl delete namespace batch-student01
kubectl apply -f manifests/namespace.yaml
kubectl apply -f manifests/deployment.yaml
```

Deleting the namespace deletes everything inside it, which is the cleanest
reset in the course. It takes up to a minute, and **anything you apply while
it is still terminating will be refused**, with a message saying so. Wait for
it:

```bash
kubectl wait --for=delete namespace/batch-student01 --timeout=90s
```

On the shared cluster, never delete a namespace that is not yours.

---

## If you see this error, do this

```
The connection to the server localhost:8080 was refused - did you specify the right host or port?
```
`kubectl` cannot find a cluster. Docker Desktop is not running, or your
cluster is stopped. `docker start batch-control-plane`, or
`kind create cluster --name batch --config ~/kind-config.yaml`.

```
No resources found in default namespace.
```
You forgot `-n yournamespace`. Your work is fine; you are looking in the
wrong place. This will happen to you about thirty times today.

```
Error from server (NotFound): namespaces "batch-student01" not found
```
Apply `namespace.yaml` before anything that lives in it. Order matters here
and nowhere else in the course.

```
error: unable to create new content in namespace batch-student01 because it is being terminated
```
You deleted the namespace and applied too soon. Wait for the delete to
finish, as in the reset block.

```
NAME    READY   STATUS             RESTARTS   AGE
notes   1/2     ImagePullBackOff   0          19s
```
The cluster cannot get your image. `describe` the pod and read the `Events:`
at the bottom; it names the image it tried and why it failed. Usually a typo
in the hash, or the package is still private.

```
NAME    READY   STATUS             RESTARTS   AGE
notes   1/2     CrashLoopBackOff   4          2m
```
Your program starts and dies, repeatedly. `describe` will not tell you why;
**`logs` will**. Add `-c app` to pick the container.

```
error: a container name must be specified for pod notes-7fd9dd5784-228mn, choose one of: [app db]
```
The Pod has two containers and you did not say which. Add `-c app`.

---

## Homework

1. Delete your Pod with `kubectl delete pod` and watch a new one appear.
   Write down how long it took to become `Running`.
2. Scale to 3 replicas with `kubectl scale`, then run
   `kubectl apply -f manifests/deployment.yaml` and write down what happened
   to the extra two.
3. Break the image tag on purpose: change one character of the hash in the
   file, apply, and record the exact `STATUS` and what `describe` said.
4. Fix it, and confirm `Running` again.
5. With 3 replicas running, POST five notes and then read the notes back
   three times. Write down what you see.

Question 5 is tomorrow's lesson, and you will understand tomorrow much faster
if you have been confused by it tonight.
