# Day 12: A Kubernetes cluster on your laptop

Do this **the night before day 12**. If your laptop cannot do it, tell the
instructor that evening and you will get a namespace on the shared cluster
instead, which works for the whole rest of the course.

## Does your laptop have room?

A cluster needs about **4 GB of free memory**, on top of what you are already
running. Check before you start:

- **macOS:** Activity Monitor, Memory tab, look at "Memory Used" against
  your total.
- **Windows:** Task Manager, Performance, Memory.

If you have 8 GB in total and most of it is in use, say so tonight. There is
no shame in it and the alternative is better than struggling.

## Install kubectl

**macOS**, if you have Homebrew:

```bash
brew install kubectl
```

**Windows**, in Windows Terminal:

```bash
winget install -e --id Kubernetes.kubectl
```

Check:

```bash
kubectl version --client
```

```
Client Version: v1.31.4
```

## Install kind

`kind` runs a Kubernetes cluster inside Docker, which you already have.

**macOS:**

```bash
brew install kind
```

**Windows:**

```bash
winget install -e --id Kubernetes.kind
```

Check:

```bash
kind version
```

```
kind v0.25.0 go1.22.9 darwin/arm64
```

## Make your cluster

Docker Desktop must be running first.

```bash
kind create cluster --name batch
```

It takes a minute or two the first time, because it downloads a node image.

```
Creating cluster "batch" ...
 ✓ Ensuring node image (kindest/node:v1.31.2) 🖼
 ✓ Preparing nodes 📦
 ✓ Writing configuration 📜
 ✓ Starting control-plane 🕹️
 ✓ Installing CNI 🔌
 ✓ Installing StorageClass 💾
Set kubectl context to "kind-batch"
```

Then prove it works:

```bash
kubectl get nodes
```

```
NAME                  STATUS   ROLES           AGE   VERSION
batch-control-plane   Ready    control-plane   45s   v1.31.2
```

One node, `Ready`. That is a Kubernetes cluster.

```bash
kubectl get pods -A
```

You will see several pods in `kube-system`. Those are Kubernetes running
itself. Leave them alone.

## If you are using the shared cluster instead

The instructor will give you two things: a **kubeconfig file** and a
**namespace name**. Save the file as `~/.kube/config` on your laptop, or
point at it per command:

```bash
export KUBECONFIG=~/Downloads/batch-kubeconfig
kubectl get nodes
```

Everything in the lab works identically. Every manifest you write names your
namespace explicitly, which is exactly why.

The one difference: you share the cluster, so use **only** your own
namespace, and never run `kubectl delete` without `-n yournamespace`.

## Stop and start

You do not need to delete the cluster between days.

```bash
docker stop batch-control-plane
docker start batch-control-plane
```

To remove it completely and start again:

```bash
kind delete cluster --name batch
```
