# Day 14 Lab: Releases you can undo, and packaging

Two halves today. First: what actually happens when you change the image,
and how to put a bad release back. Second: you stop writing seven files by
hand.

```bash
cd ~/notes-app
git switch main
git pull
git switch -c helm
```

---

## Part 1: Watching a rollout

Change the image tag in `manifests/deployment.yaml` to a different commit
hash of yours, then:

```bash
kubectl apply -f manifests/deployment.yaml
kubectl -n batch-student01 rollout status deployment/notes
```

```
Waiting for deployment "notes" rollout to finish: 1 old replicas are pending termination...
deployment "notes" successfully rolled out
```

Read that first line carefully, because it tells you how this works. The old
Pod is still running while the new one starts. Kubernetes does not stop the
old version and then start the new one; it starts the new one, waits for it
to become **ready**, and only then removes the old one.

That is a **rolling update**, and it is why yesterday's readiness probe
matters. Without a readiness probe, "ready" means "the process started",
which is a lie your users pay for.

Run it with three replicas to see it properly:

```bash
kubectl -n batch-student01 scale deployment/notes --replicas=3
kubectl -n batch-student01 get pods -l app=notes -w
```

Change the tag again, apply, and watch the `-w` output. Pods are replaced a
few at a time, never all at once.

---

## Part 2: Putting it back

```bash
kubectl -n batch-student01 rollout history deployment/notes
```

```
deployment.apps/notes 
REVISION  CHANGE-CAUSE
1         <none>
2         <none>
```

Kubernetes kept the old versions. `CHANGE-CAUSE` is `<none>` because nothing
told it why, which is normal and is why the revision number alone is rarely
enough to know what you are going back to.

Now break it on purpose. Change the image tag to something that does not
exist, apply, and:

```bash
kubectl -n batch-student01 rollout status deployment/notes --timeout=25s
```

```
Waiting for deployment "notes" rollout to finish: 1 old replicas are pending termination...
error: timed out waiting for the condition
```

```bash
kubectl -n batch-student01 get pods -l app=notes
```

```
NAME                     READY   STATUS             RESTARTS   AGE
notes-668fffdb9d-9zsvl   1/1     Running            0          10m
notes-7494c4fdcb-r9vzj   0/1     ImagePullBackOff   0          25s
```

**Your application is still up.** The broken Pod never became ready, so the
old one was never removed. The rollout is stuck, not failed, and nobody
using your application has noticed.

Put it back:

```bash
kubectl -n batch-student01 rollout undo deployment/notes
```

```
deployment.apps/notes rolled back
```

```bash
kubectl -n batch-student01 rollout status deployment/notes
```

One command, and you are on the previous version.

**But: `rollout undo` changes the cluster and not your file.** The next
`kubectl apply -f manifests/` puts the broken tag straight back. Fix the
file. `undo` buys you time, not a fix.

---

## Part 3: Requests and limits

Open `manifests/deployment.yaml` and add this under the `app` container, at
the same indentation as `readinessProbe`:

```yaml
          resources:
            requests:
              cpu: 50m
              memory: 64Mi
            limits:
              cpu: 500m
              memory: 256Mi
```

Two different things, often confused:

- **requests** are what the scheduler reserves. A node must have this much
  free or your Pod is not placed there at all. This is how Kubernetes decides
  where things go.
- **limits** are the ceiling. Go past the **memory** limit and your container
  is killed. Go past the **cpu** limit and it is throttled, which is slower
  but survivable.

`50m` is fifty thousandths of a CPU core. `64Mi` is 64 mebibytes.

```bash
kubectl apply -f manifests/deployment.yaml
kubectl -n batch-student01 describe pod -l app=notes | grep -A6 Limits
```

Without requests, the scheduler thinks your Pod needs nothing and will pack
too much onto one node. Without limits, one leaking container can take a
whole node down with it. This is the least glamorous YAML in the course and
the most likely to be the actual cause of a 3am problem.

---

## Part 4: Why a chart

Count what you are managing: a namespace, a ConfigMap, a Secret, two
Deployments, two Services, an Ingress. Seven files, with your namespace
written into every one of them and your image tag written into one.

Now imagine a test copy alongside it. You would copy all seven and edit the
same four values in each.

A **Helm chart** is those files with the changeable parts pulled out into one
place.

Install Helm:

```bash
brew install helm
```

On Windows, in your WSL terminal (not `winget`, which installs it where WSL
cannot use it):

```bash
curl -fLo /tmp/helm.tar.gz https://get.helm.sh/helm-v3.16.3-linux-amd64.tar.gz
tar -xzf /tmp/helm.tar.gz -C /tmp
sudo install -m 755 /tmp/linux-amd64/helm /usr/local/bin/helm
```

```bash
helm version --short
```

```
v3.16.3+gcfd0749
```

On a Mac you may see version 4. The chart steps today work on both.

---

## Part 5: Building the chart

```bash
mkdir -p chart/templates
nano chart/Chart.yaml
```

```yaml
apiVersion: v2
name: notes
description: The notes application and its database
type: application
version: 0.1.0
appVersion: "1.0.0"
```

`version` is the chart's own version. `appVersion` is the version of the
software it installs. They are different numbers for different things and
mixing them up is a common beginner mistake.

```bash
nano chart/values.yaml
```

```yaml
replicaCount: 1

image:
  repository: ghcr.io/YOUR-ORG/notes-app
  tag: latest
  pullPolicy: IfNotPresent

config:
  port: "8080"
  postgresUser: notes
  postgresDb: notes

postgres:
  password: change-me-before-you-install-this
  image: postgres:16

ingress:
  enabled: true
  className: nginx
  host: student01.notes.local

resources:
  requests:
    cpu: 50m
    memory: 64Mi
  limits:
    cpu: 500m
    memory: 256Mi
```

**This file is the whole point.** Everything a person installing your
application might reasonably want to change is here, in one place, and
nothing else is.

Now the templates. Copy your day 13 manifests into `chart/templates/` and
replace the parts that vary. Start with the Service, which is the smallest:

```bash
nano chart/templates/service.yaml
```

```yaml
apiVersion: v1
kind: Service
metadata:
  name: {{ .Release.Name }}
spec:
  selector:
    app: {{ .Release.Name }}
  ports:
    - port: 80
      targetPort: 8080
```

Three things changed from your manifest:

- `{{ ... }}` is a hole that gets filled in.
- `.Release.Name` is what you call the installation, not what is in any
  file. Install it twice under two names and you get two independent copies.
- **`namespace:` is gone.** Helm puts everything in the namespace you give
  on the command line, so hardcoding it would fight the tool.

The ConfigMap, pulling values out of `values.yaml`:

```yaml
apiVersion: v1
kind: ConfigMap
metadata:
  name: {{ .Release.Name }}-config
data:
  PORT: {{ .Values.config.port | quote }}
  POSTGRES_USER: {{ .Values.config.postgresUser | quote }}
  POSTGRES_DB: {{ .Values.config.postgresDb | quote }}
```

`.Values.config.port` reads `config: port:` from `values.yaml`. `| quote`
wraps it in quotes, which a ConfigMap requires for every value.

The Secret is the same shape with `stringData:`. The two Deployments and the
Service for the database are your day 13 files with `{{ .Release.Name }}` in
the names and labels, `{{ .Values.image.repository }}:{{ .Values.image.tag }}`
for the image, `{{ .Values.replicaCount }}` for the replicas, and

```yaml
          resources:
{{ toYaml .Values.resources | indent 12 }}
```

for the whole resources block at once.

**One thing to get right:** `DATABASE_URL` must point at the database's
Service, whose name is now `{{ .Release.Name }}-db`:

```yaml
              value: postgresql://{{ .Values.config.postgresUser }}:$(POSTGRES_PASSWORD)@{{ .Release.Name }}-db:5432/{{ .Values.config.postgresDb }}
```

And the Ingress gets a switch around it:

```yaml
{{- if .Values.ingress.enabled }}
apiVersion: networking.k8s.io/v1
kind: Ingress
...
{{- end }}
```

---

## Part 6: Look before you install

**Never install a chart you have not templated.** This renders the YAML and
prints it without touching the cluster:

```bash
helm template notes ./chart
```

Read it. It should look like your day 13 manifests with your values filled
in. If something is wrong, it is wrong here, where it costs you nothing.

```bash
helm lint ./chart
```

```
1 chart(s) linted, 0 chart(s) failed
```

---

## Part 7: Install it

First put your own details into `values.yaml`, since they are not secret and
they do not change between installs:

- `image.repository`: `ghcr.io/YOUR-ORG/notes-app`
- `ingress.host`: `helm-student01.notes.local`

Then use a **new namespace**, so your day 13 stack stays up and you can
compare.

```bash
helm install notes ./chart -n helm-student01 --create-namespace --set image.tag=YOUR-COMMIT-HASH --set postgres.password=pick-something
```

```
NAME: notes
LAST DEPLOYED: Wed Dec 16 05:34:38 2026
NAMESPACE: helm-student01
STATUS: deployed
REVISION: 1
TEST SUITE: None
```

```bash
kubectl -n helm-student01 get pods,svc,ingress
```

```
NAME                           READY   STATUS    RESTARTS      AGE
pod/notes-65c9979655-whbzc     1/1     Running   2 (28s ago)   31s
pod/notes-db-9467868c8-rpndq   1/1     Running   0             31s

NAME               TYPE        CLUSTER-IP     EXTERNAL-IP   PORT(S)    AGE
service/notes      ClusterIP   10.43.150.60   <none>        80/TCP     31s
service/notes-db   ClusterIP   10.43.12.196   <none>        5432/TCP   31s
```

Seven objects, one command. That is the whole argument for Helm.

Notice what went where. Things that are the same every time live in
`values.yaml` and are committed. Things that change per install, or that must
never be committed, go on the command line: the image tag, because it changes
every release, and the password, because it is a password.

---

## Part 8: Upgrade and roll back

```bash
helm upgrade notes ./chart -n helm-student01 --reuse-values --set image.tag=ANOTHER-HASH
```

```
Release "notes" has been upgraded. Happy Helming!
REVISION: 2
```

`--reuse-values` keeps everything you set last time. Without it, every value
you passed before goes back to its default, including your password, and your
application breaks in a way that takes a while to understand.

```bash
helm history notes -n helm-student01
```

```
REVISION	UPDATED                 	STATUS    	CHART      	APP VERSION	DESCRIPTION
1       	Wed Dec 16 05:34:38 2026	superseded	notes-0.1.0	1.0.0      	Install complete
2       	Wed Dec 16 05:35:24 2026	deployed  	notes-0.1.0	1.0.0      	Upgrade complete
```

```bash
helm rollback notes 1 -n helm-student01
```

```
Rollback was a success! Happy Helming!
```

**Read the `STATUS` column before you roll back.** A revision marked
`failed` is a revision that did not work, and rolling back to it gives you
the same failure again. Go back to the last one marked `superseded` or
`deployed`.

**Rule: if you installed with Helm, change it with Helm.** `kubectl edit` or
`kubectl rollout undo` on a Helm-managed Deployment leaves Helm believing
something that is not true, and the next `helm upgrade` undoes your change
without mentioning it.

To remove everything:

```bash
helm uninstall notes -n helm-student01
```

---

## Part 9: Commit it

```bash
git add chart manifests .gitignore
git commit -m "Add resource limits and a Helm chart"
git push -u origin helm
```

---

## Stretch task

Add a value that turns the ingress off, if you have not already.

1. Put `{{- if .Values.ingress.enabled }}` and `{{- end }}` around the whole
   of `chart/templates/ingress.yaml`.
2. Prove it both ways without touching the cluster:

```bash
helm template notes ./chart | grep "kind: Ingress"
helm template notes ./chart --set ingress.enabled=false | grep "kind: Ingress"
```

The first prints one line, the second prints nothing.

Then the harder one: install a **second** copy alongside the first, in the
same namespace, under a different release name and hostname.

```bash
helm install notes-test ./chart -n helm-student01 --set image.tag=YOUR-HASH --set postgres.password=something --set ingress.host=test-student01.notes.local
```

Two complete copies of the stack, from one chart, side by side. Look at
`kubectl -n helm-student01 get all` and work out why nothing collided.

---

## Catch-up block

Missed today? This leaves you where day 15 starts.

```bash
cd ~/notes-app
git switch main
git pull
helm version --short
helm template notes ./chart | head -40
helm install notes ./chart -n helm-student01 --create-namespace --set image.tag=YOUR-COMMIT-HASH --set postgres.password=pick-something
kubectl -n helm-student01 get pods
```

Two Pods `Running`. Then do Part 2 by hand on your day 13 stack: break the
image tag, see the rollout stick, and `rollout undo` it. That one is worth
feeling for yourself.

---

## Reset block

```bash
helm uninstall notes -n helm-student01
helm install notes ./chart -n helm-student01 --create-namespace --set image.tag=YOUR-COMMIT-HASH --set postgres.password=pick-something
```

If Helm itself is confused, `helm uninstall` and install again. Unlike the
raw manifests, there is nothing left behind to clean up by hand.

---

## If you see this error, do this

```
Error: INSTALLATION FAILED: cannot re-use a name that is still in use
```
You already have a release with that name in that namespace. Either
`helm upgrade` it, or `helm uninstall` it first.

```
Error: UPGRADE FAILED: Deployment.apps "notes" is invalid: spec.template.spec.containers[0].resources.requests: Invalid value: "64Mi": must be less than or equal to memory limit of 16Mi
```
You lowered a limit below its request. A request can never exceed its limit.
Lower both or neither.

```
NAME                     READY   STATUS             RESTARTS      AGE
notes-7488648676-6w69f   0/1     CrashLoopBackOff   4 (13s ago)   111s
```
Could be anything, so look:

```bash
kubectl -n helm-student01 describe pod -l app=notes | grep -A2 "Last State"
```

```
    Last State:     Terminated
      Reason:       OOMKilled
      Exit Code:    137
```
`OOMKilled` and exit code 137 mean the memory limit was too low. Your program
did not crash; Kubernetes killed it. Raise `resources.limits.memory`.

```
Error: UPGRADE FAILED: ... Rollback "notes" failed
```
You rolled back to a revision that `helm history` shows as `failed`. Pick one
marked `superseded`.

```
error: timed out waiting for the condition
```
The rollout is stuck: the new Pod never became ready. `get pods` will show it
beside the old one. Your users are fine. `kubectl rollout undo`, or
`helm rollback`, then fix the file.

```
Error: template: notes/templates/deployment.yaml:10:20: executing "notes/templates/deployment.yaml" at <.Values.image.repo>: nil pointer evaluating interface {}.repo
```
A template asks for a value that `values.yaml` does not have. The message
names the file, the line, and the key. Usually a typo, or `repo` where you
wrote `repository`.

```
# nothing happened, the image did not change
```
A `--set` whose key does not exist is accepted silently and creates a new
unused value. `--set imageTag=x` is not `--set image.tag=x`. Prove it with
`helm template notes ./chart --set ... | grep image:` instead of guessing.

---

## Homework

1. `helm upgrade` to a different image tag, then `helm history`, then
   `helm rollback` to revision 1. Write down each command's output.
2. Break the memory limit (`--set resources.limits.memory=24Mi`,
   `--set resources.requests.memory=16Mi`) and record exactly what
   `describe` says about the last state.
3. Fix it with a rollback.
4. Run `helm template notes ./chart --set imageTag=broken | grep image:`
   and then `--set image.tag=broken`, and write down the difference.
5. Install a second release alongside the first, then
   `helm uninstall` it.

Tomorrow you put the whole thing together, from an empty laptop to a running
application, and you will be given a choice: seven `kubectl apply` commands,
or one `helm install`. Have both working tonight.
