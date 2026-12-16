# Day 15: Monitoring demo (instructor only)

25 minutes, on your cluster, on the projector. **No student laptops.** Say so
at the start or you will lose half the room to their own screens.

There is no student handout for this and that is deliberate. Installing a
monitoring stack is not a beginner lab; seeing what one is for, on the
application they built, is a beginner lesson.

---

## The night before

This pulls several hundred megabytes and takes about eight minutes to settle.
Do not do it in front of the room.

```bash
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update
```

```bash
helm install monitoring prometheus-community/kube-prometheus-stack -n monitoring --create-namespace --set alertmanager.enabled=false --set grafana.adminPassword=admin --version 65.5.1 --timeout 12m
```

Verified with **chart version 65.5.1**. Alertmanager is off because alerting
needs somewhere to send alerts and that is a different lesson.

```bash
kubectl -n monitoring get pods
```

This is the real output from building this demo, on a cluster running inside
Docker:

```
NAME                                                   READY   STATUS                 RESTARTS   AGE
monitoring-grafana-68cf56fb7c-tf44z                    3/3     Running                0          7m30s
monitoring-kube-prometheus-operator-5fdd9b7d4c-qzjvn   1/1     Running                0          7m30s
monitoring-kube-state-metrics-78f676469c-ng78h         1/1     Running                0          7m30s
monitoring-prometheus-node-exporter-sbmpb              0/1     CreateContainerError   0          7m30s
prometheus-monitoring-kube-prometheus-prometheus-0     2/2     Running                0          7m9s
```

Four of five. `node-exporter` failed, with:

```
Error: failed to generate container spec: path "/" is mounted on "/" but it is not a shared or slave mount
```

On an ordinary cluster it is `1/1 Running`; this failure is specific to a
node that is itself a container. **It does not affect this demo.** It costs
only **node**-level metrics, meaning whole-machine CPU and disk. Every metric
below is **pod**-level, from the kubelet and kube-state-metrics, and all of
them were verified working with node-exporter in that state.

If you intend to show node graphs as well, test them the night before.

Then get Grafana on screen:

```bash
kubectl -n monitoring port-forward svc/monitoring-grafana 3000:80
```

`http://localhost:3000`, user `admin`, password `admin`. Log in the night
before so the password prompt is not part of your demo.

---

## The demo

### 1. The framing (3 minutes, no screen)

Ask: for fifteen days, how have you found out that something was broken?

The answer is always the same: they looked. They ran `get pods`. They ran
`logs`. They noticed.

Then: that works for one application and one person who happens to be
looking. How do you find out at 3am, with forty applications, when you are
asleep?

That is the whole subject. Everything on screen next is in service of that
one sentence.

### 2. What is actually running (5 minutes)

Grafana, **Dashboards**, then **Kubernetes / Compute Resources / Namespace
(Pods)**. Pick a student's namespace, or your own capstone namespace.

Point at three things and nothing else:

- **CPU**, which is nearly flat and nearly zero. Say the number out loud.
  Their application is doing almost nothing, which is normal and is what
  makes requests and limits a guessing game early on.
- **Memory**, which is around **31 MiB** for this application.
- The **number of lines**: one per Pod. Three, for a student who did the
  capstone.

Then connect it straight back to yesterday, because this is the payoff:

> Yesterday we set the memory limit to 24 MiB and the container was
> `OOMKilled`. There is the reason, on the graph. It needs 31.

That is the single most valuable thing in this demo: a number they guessed
at yesterday, measured today. Say that you do not have to guess, and that
measuring first is the entire point of having this.

### 3. Restarts (5 minutes)

Grafana, **Explore**, and type:

```
kube_pod_container_status_restarts_total{namespace="YOURNAMESPACE", container="app"}
```

Verified: this reports exactly what the `RESTARTS` column of
`kubectl get pods` shows, per Pod.

Ask the room what number they expect. Then show it. Pods that restarted
during the capstone show it here, permanently, including restarts from
before the thing was working, which `kubectl get pods` loses as soon as the
Pod is replaced.

Say: this is the first thing on screen that **remembers**. Their eyes do not.

### 4. Kill something (7 minutes)

Keep the namespace Pods dashboard up, with a short time range, say 15
minutes.

```bash
kubectl -n YOURNAMESPACE delete pod SOME-POD-NAME
```

Watch for about a minute. On screen: the deleted Pod's line stops, and a new
line appears with a new name.

Verified by query, before and after:

```
  cap-7d6796c78b-stpv7 = 31.2 MiB
  cap-7d6796c78b-kqh8h = 31.3 MiB
  cap-7d6796c78b-v54w2 = 31.2 MiB
```

```
  cap-7d6796c78b-stpv7 = 31.2 MiB
  cap-7d6796c78b-v54w2 = 31.2 MiB
  cap-7d6796c78b-fpd5n = 31.6 MiB
```

Draw out the two readings of that picture, which is the real lesson:

- The **application** never went down. Three replicas, one died, a new one
  arrived, and the Service kept serving the whole time.
- The **Pod** is gone forever and so is everything that was inside it. Its
  name will never come back. Anything written to its disk is gone.

Then say the sentence that ties the fortnight together: **Pods are
disposable, and everything you have learned about Services, probes,
Deployments and volumes exists because Pods are disposable.**

### 5. What this does not do (5 minutes)

Be honest, because a dashboard is seductive and they will overrate it.

- **Nobody is watching this.** Graphs do not wake anyone up. That is
  alerting, which is off, and which needs a decision about what is worth
  waking a person for. That decision is the hard part, not the software.
- **There are no logs here.** Prometheus stores numbers, not text. Finding
  out *why* something restarted is still `kubectl logs`, or a separate log
  system.
- **It is not free.** This install is heavier than the application it is
  watching. On a real cluster, monitoring is a budget line.
- **Most of these dashboards are not for them.** Point at the dashboard list
  and say most are about the cluster's own internals, which is somebody
  else's job, and that two dashboards and three queries cover almost
  everything they will actually need.

Close with the question to leave them with: **what would you want to be woken
up for?** Take two or three answers and do not resolve it. It is a good
argument and it is the next thing they will learn.

---

## Clean up, or do not

Leave it installed if the cluster is yours; it is useful. To remove it:

```bash
helm uninstall monitoring -n monitoring
kubectl delete namespace monitoring
```

The CRDs it installed stay behind on purpose. That is normal Helm behaviour
for CRDs and worth one sentence if anyone asks.
