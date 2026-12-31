# Day 13 Lab: Services, configuration, and probes

Yesterday your application and its database shared a Pod, and with three
replicas you had three databases. Today you fix that properly, give the
application a stable address, move the password somewhere sensible, and tell
Kubernetes what "working" means.

```bash
cd ~/notes-app
git switch main
git pull
git switch -c add-services
```

---

## Part 1: Why yesterday was wrong

Last night's homework asked you to POST five notes with three replicas and
read them back three times. You got different answers each time.

Here is the proof, if you still have three replicas:

```bash
for p in $(kubectl -n batch-student01 get pods -l app=notes -o name); do
  echo -n "$p: "
  kubectl -n batch-student01 exec "$p" -c db -- psql -U notes -d notes -tAc "SELECT count(*) FROM notes;"
done
```

Three Pods, three databases, three different counts. The database was inside
the Pod, so copying the Pod copied the database.

Scale back down before you start:

```bash
kubectl -n batch-student01 scale deployment/notes --replicas=1
```

---

## Part 2: Configuration out of the manifest

Two new objects, and the difference between them is the point.

```bash
nano manifests/configmap.yaml
```

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: notes-config
  namespace: batch-student01
data:
  PORT: "8080"
  POSTGRES_USER: notes
  POSTGRES_DB: notes
```

```bash
nano manifests/secret.example.yaml
```

```yaml
apiVersion: v1
kind: Secret
metadata:
  name: notes-secret
  namespace: batch-student01
type: Opaque
stringData:
  POSTGRES_PASSWORD: change-me-before-you-apply-this
```

Now copy it to the real one and put your own password in:

```bash
cp manifests/secret.example.yaml manifests/secret.yaml
nano manifests/secret.yaml
```

Add the real one to `.gitignore`, the same move as day 9's `.env`:

```bash
echo "manifests/secret.yaml" >> .gitignore
```

```bash
kubectl apply -f manifests/configmap.yaml
kubectl apply -f manifests/secret.yaml
```

Now look at what a Secret actually is:

```bash
kubectl -n batch-student01 get secret notes-secret -o jsonpath='{.data.POSTGRES_PASSWORD}' | base64 -d
```

Your password, in plain text, printed by one command.

**A Secret is not encrypted.** It is base64-encoded, which is an encoding and
not a protection. What it gives you is that the password is not written in
your Deployment and not in git. Anyone who can read Secrets in your namespace
can read your password, and that is by design.

So why two objects instead of one? Because the cluster treats them
differently: Secrets are not printed in `describe` output, are kept out of
logs, and can be restricted separately. The real value is that **you now have
a convention**: non-secret settings here, secret ones there, and neither in
the Deployment.

---

## Part 3: The database, in its own Deployment

```bash
nano manifests/postgres.yaml
```

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: db
  namespace: batch-student01
  labels:
    app: db
spec:
  replicas: 1
  selector:
    matchLabels:
      app: db
  template:
    metadata:
      labels:
        app: db
    spec:
      containers:
        - name: postgres
          image: postgres:16
          ports:
            - containerPort: 5432
          env:
            - name: POSTGRES_USER
              valueFrom:
                configMapKeyRef:
                  name: notes-config
                  key: POSTGRES_USER
            - name: POSTGRES_DB
              valueFrom:
                configMapKeyRef:
                  name: notes-config
                  key: POSTGRES_DB
            - name: POSTGRES_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: notes-secret
                  key: POSTGRES_PASSWORD
          readinessProbe:
            exec:
              command: ["pg_isready", "-U", "notes"]
            initialDelaySeconds: 3
            periodSeconds: 2
---
apiVersion: v1
kind: Service
metadata:
  name: db
  namespace: batch-student01
spec:
  selector:
    app: db
  ports:
    - port: 5432
      targetPort: 5432
```

Two objects in one file, separated by `---`. That is normal and common.

`valueFrom` is how a container reads a value from a ConfigMap or a Secret
instead of having it written inline. The `key` must match the key in the
object exactly, and getting it wrong is this session's second breakage.

---

## Part 4: What a Service is

A Pod's address changes every time it is replaced. You saw that yesterday:
delete a Pod, and the replacement has a different name and a different
address. So nothing can ever be configured with a Pod's address.

A **Service** is a stable name and address that always points at whichever
Pods are currently alive and ready.

```bash
nano manifests/service.yaml
```

```yaml
apiVersion: v1
kind: Service
metadata:
  name: notes
  namespace: batch-student01
spec:
  selector:
    app: notes
  ports:
    - port: 80
      targetPort: 8080
```

- `selector` matches **Pod labels**. Not Deployment names, not Pod names.
- `port` is what the Service answers on. `targetPort` is the port on the Pod.
  They are allowed to differ and here they do, deliberately, so you have to
  think about which is which.

Now update the application's Deployment: one container, the database by its
Service name, values from the ConfigMap and Secret, and probes.

```bash
nano manifests/deployment.yaml
```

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
            - name: PORT
              valueFrom:
                configMapKeyRef:
                  name: notes-config
                  key: PORT
            - name: POSTGRES_PASSWORD
              valueFrom:
                secretKeyRef:
                  name: notes-secret
                  key: POSTGRES_PASSWORD
            - name: DATABASE_URL
              value: postgresql://notes:$(POSTGRES_PASSWORD)@db:5432/notes
          livenessProbe:
            httpGet:
              path: /health
              port: 8080
            initialDelaySeconds: 10
            periodSeconds: 10
          readinessProbe:
            httpGet:
              path: /health
              port: 8080
            initialDelaySeconds: 2
            periodSeconds: 2
```

`DATABASE_URL` says `db`, not `localhost`. On day 9 Compose did this for you;
here you write the Service and the name comes from it.

Notice `$(POSTGRES_PASSWORD)` inside `DATABASE_URL`. Kubernetes substitutes
environment variables declared earlier in the same list, so the password
reaches the connection string without ever being written in this file.

Apply everything:

```bash
kubectl apply -f manifests/
kubectl -n batch-student01 get pods,svc
```

```
NAME                         READY   STATUS    RESTARTS      AGE
pod/db-78d4996f78-tdf9r      1/1     Running   0             24s
pod/notes-668fffdb9d-ht9fn   1/1     Running   2 (22s ago)   24s

NAME            TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE
service/db      ClusterIP   10.43.15.156   <none>        5432/TCP   24s
service/notes   ClusterIP   10.43.122.78   <none>        80/TCP     24s
```

---

## Part 5: The command that proves a Service works

A Service with a wrong selector looks completely healthy. This is the command
that tells you the truth:

```bash
kubectl -n batch-student01 get endpoints
```

A line saying `v1 Endpoints is deprecated` is only a warning. Ignore it.

```
NAME    ENDPOINTS         AGE
db      10.42.0.21:5432   36s
notes   10.42.0.20:8080   36s
```

An **endpoint** is a Pod the Service actually found. One address each here.

If a Service has no endpoints it still exists, still has an address, still
answers DNS, and goes nowhere. You will see that in the clinic, and from then
on this is the first command you run whenever something cannot reach
something else.

Add it to your day 4 card as question 2a: does the Service have endpoints?

---

## Part 6: Probes

Two probes, two different questions. Beginners mix them up constantly, so
learn them as questions rather than as names:

- **Liveness**: is this container wedged and in need of a restart? If it
  fails, Kubernetes kills the container and starts it again.
- **Readiness**: should this container be sent traffic right now? If it
  fails, the Pod is removed from the Service's endpoints, but left running.

Readiness is the one that solves day 9's problem. A Pod that is starting up
is not ready, so no traffic reaches it, so a slow start is not an outage.

Watch it work:

```bash
kubectl -n batch-student01 delete pod -l app=notes
kubectl -n batch-student01 get pods -l app=notes -w
```

The new Pod goes `0/1 Running`, then `1/1 Running` a second or two later. In
that gap it was alive but not ready, and the Service was not sending it
anything. Ctrl+C to stop watching.

---

## Part 7: A way in from outside

Until now you have used `port-forward`, which only works while your terminal
is open. An **Ingress** is the real answer: one entry point into the cluster,
routing by hostname.

An Ingress needs a **controller**, which is a program in the cluster that
actually does the routing. **On your own kind cluster, install it now.** On
the shared cluster your instructor already has, so skip this.

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.11.3/deploy/static/provider/kind/deploy.yaml
kubectl -n ingress-nginx rollout status deployment/ingress-nginx-controller --timeout=180s
```

```
deployment "ingress-nginx-controller" successfully rolled out
```

Wait for that line before you go on. If it times out, see the error section
at the end of this handout.

```bash
nano manifests/ingress.yaml
```

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: notes
  namespace: batch-student01
spec:
  ingressClassName: nginx
  rules:
    - host: student01.notes.local
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: notes
                port:
                  number: 80
```

Use your own name in `host:`. That is the point of host-based routing: many
students, one cluster, one address, different hostnames.

```bash
kubectl apply -f manifests/ingress.yaml
kubectl -n batch-student01 get ingress
```

```
NAME    CLASS   HOSTS                   ADDRESS     PORTS   AGE
notes   nginx   student01.notes.local   localhost   80      24s
```

`ADDRESS` can take half a minute to appear. On kind it says `localhost`,
meaning your own laptop, whose address is `127.0.0.1`. On the shared cluster
it is a different address; use that one instead below.

That hostname is not real, so your computer cannot look it up. Tell it the
answer, using day 4's file:

```bash
sudo nano /etc/hosts
```

Add one line. It must start with a number, not the word `localhost`:

```
127.0.0.1   student01.notes.local
```

**On Windows, do it twice.** The file above is for your WSL terminal. Your
browser is a Windows program and reads a different file, and WSL rebuilds its
own copy from the Windows one when it restarts. Run this in the WSL terminal,
say yes to the administrator prompt, add the same line in Notepad, and save:

```bash
powershell.exe -Command "Start-Process notepad 'C:\Windows\System32\drivers\etc\hosts' -Verb RunAs"
```

```bash
curl http://student01.notes.local/health
```

```
{"status":"ok"}
```

Then open that address in your browser:

```bash
open http://student01.notes.local
```

`open` is a Mac command. In WSL use:

```bash
explorer.exe http://student01.notes.local
```

No port number. This is the first time all fortnight that your application
has had a real address rather than a port on your laptop, and it is the
address a colleague would be given. The `served by` line now shows a Pod
name, not a container id, because the thing answering you is scheduled by
Kubernetes.

Day 4's `/etc/hosts` and day 4's names, used for real.

---

## Part 8: Prove the split worked

The whole point of today: the database is no longer inside the application's
Pod, so destroying the application does not destroy the data.

```bash
curl -X POST http://student01.notes.local/notes -H "Content-Type: application/json" -d '{"text":"survives a pod delete"}'
```

```
{"id":1,"text":"survives a pod delete"}
```

```bash
kubectl -n batch-student01 delete pod -l app=notes
kubectl -n batch-student01 wait --for=condition=available deployment/notes --timeout=120s
curl http://student01.notes.local/notes
```

```
[{"created_at":"2026-12-16T05:26:44.653556+00:00","id":1,"text":"survives a pod delete"}]
```

The application Pod was destroyed and rebuilt, and the note is still there.
Yesterday that would have deleted the database with it.

Now scale up and see the difference from yesterday:

```bash
kubectl -n batch-student01 scale deployment/notes --replicas=3
curl http://student01.notes.local/notes
curl http://student01.notes.local/notes
curl http://student01.notes.local/notes
```

Same answer every time, from three different Pods, because there is one
database behind all of them.

```bash
kubectl apply -f manifests/deployment.yaml
```

### One honest limitation

Delete the **database** Pod and the notes are gone: the data is inside that
Pod's own filesystem, exactly as on day 7 before you learned about volumes. A
real deployment gives the database a PersistentVolumeClaim, which is the
cluster's version of day 7's `-v notesdata:`. It is not in this course, and
now you know the name of what is missing.

---

## Part 9: Commit it

```bash
git add manifests/ .gitignore
git commit -m "Split out the database, add services, config, secrets and probes"
git push -u origin add-services
```

Check **Files changed** on the pull request. `manifests/secret.yaml` must not
be there. `secret.example.yaml` should be.

---

## Stretch task

Change a value in the ConfigMap and discover that nothing happens.

1. Change `PORT` in `manifests/configmap.yaml` to `8081`.
2. Apply it, and `kubectl -n YOURNS get pods`.
3. Nothing restarts. `curl` still works on the old port. Why?
4. Now run `kubectl -n YOURNS rollout restart deployment/notes` and watch.

Then answer: if a ConfigMap change does not reach a running Pod, how would
you make sure a configuration change is actually applied? There is more than
one right answer, and this is a real argument people have.

---

## Catch-up block

Missed today? This leaves you where day 14 starts. On your own kind cluster,
install the Ingress controller from Part 7 first.

```bash
cd ~/notes-app
git switch main
git pull
cp manifests/secret.example.yaml manifests/secret.yaml
nano manifests/secret.yaml
kubectl apply -f manifests/namespace.yaml
kubectl apply -f manifests/configmap.yaml
kubectl apply -f manifests/secret.yaml
kubectl apply -f manifests/
kubectl -n batch-student01 get pods,svc,endpoints,ingress
```

You want two Pods `Running`, two Services with endpoints, and an Ingress with
an address. Then do Part 5 and Part 6 by hand; `get endpoints` and the two
probes are what the rest of the course assumes you know.

---

## Reset block

```bash
kubectl delete namespace batch-student01
kubectl wait --for=delete namespace/batch-student01 --timeout=120s
kubectl apply -f manifests/namespace.yaml
kubectl apply -f manifests/configmap.yaml
kubectl apply -f manifests/secret.yaml
kubectl apply -f manifests/
```

Apply the namespace first, then the ConfigMap and Secret, then everything
else. A Pod whose ConfigMap does not exist yet will not start, and will tell
you so.

---

## If you see this error, do this

```
NAME    ENDPOINTS   AGE
notes   <none>      110s
```
The Service found no Pods. Its `selector` does not match your Pod labels.
Compare `spec.selector` in the Service with
`spec.template.metadata.labels` in the Deployment, character by character.

```
NAME                     READY   STATUS                       RESTARTS   AGE
notes-7c59fc54dc-7x67r   0/1     CreateContainerConfigError   0          20s
```
A ConfigMap or Secret key the container asks for does not exist. `describe`
the Pod; it names the exact key:

```
Error: couldn't find key POSTGRES_PASSWD in Secret batch-student01/notes-secret
```

```
NAME                     READY   STATUS    RESTARTS   AGE
notes-7db569bb68-7ffms   0/1     Running   0          25s
```
`Running` but not ready, and it stays that way. The readiness probe is
failing. `describe` the Pod:

```
Warning  Unhealthy  1s (x13 over 23s)  kubelet  Readiness probe failed: HTTP probe failed with statuscode: 404
```
A 404 means the path is wrong. Check `path:` against what your application
actually serves.

```
Error from server (NotFound): configmaps "notes-config" not found
```
Apply the ConfigMap before the Deployment that reads it.

```
psycopg.OperationalError: connection failed: connection to server at "10.43.15.156", port 5432 failed: FATAL:  password authentication failed for user "notes"
```
You changed the password in the Secret **after** the database had already
started. Postgres only reads `POSTGRES_PASSWORD` when it sets up an empty
database; after that the old password is the real one, and changing the
Secret changes only what the application sends.

Since there is no volume today, deleting the database Pod gives you a fresh
empty database with the new password, and loses your notes:

```bash
kubectl -n batch-student01 delete pod -l app=db
```

Worth remembering for when there **is** a volume: then this does not fix it,
and you have to change the password inside the database itself.

```
curl: (6) Could not resolve host: student01.notes.local
```
Day 4, card question 6. You have not added the line to `/etc/hosts`, or you
typed the hostname differently in the two places.

```
curl: (7) Failed to connect to student01.notes.local port 80
```
The name resolves, but nothing answers there. Either the Ingress controller
is not installed, or the address in `/etc/hosts` is wrong: it is `127.0.0.1`
on kind, and the `ADDRESS` column on the shared cluster.

```
ingress-nginx-controller-746c8469d8-wcr5w   0/1     Pending     0          41s
```
Your cluster was made without `kind-config.yaml`, so the controller has
nowhere to run. Make the cluster again. This deletes everything in it, which
is fine because your files are the truth:

```bash
kind delete cluster --name batch
kind create cluster --name batch --config ~/kind-config.yaml
```

If you have no `~/kind-config.yaml`, copy it from day 12's `install.md`. Then
install the controller again from Part 7, and run the last four commands of
the reset block above.

```
503 Service Temporarily Unavailable
```
The controller works but no application Pod is ready yet. Normal for about a
minute after starting your cluster. If it lasts, run `get endpoints`.

```
404 Not Found
nginx
```
The Ingress controller answered, but has no rule for that hostname. Check
`host:` in your Ingress matches what you typed in `/etc/hosts` and in `curl`.

---

## Homework

1. Break the Service's `selector` on purpose (change `app: notes` to
   `app: note`), apply, and record what `get endpoints` says and what `curl`
   does.
2. Fix it, and confirm the endpoint comes back.
3. Change the readiness probe's `path` to `/healthz`, apply, and record what
   `get pods` and `describe` say. Pay attention to whether the **old** Pod
   is still serving.
4. Fix it.
5. With 3 replicas, POST five notes and read them back three times. Compare
   with last night's answer to the same question.

Question 3 has a detail worth finding on your own: when the new Pod never
becomes ready, Kubernetes does not take the old one away. Write down what
that means for a deployment that is broken.
