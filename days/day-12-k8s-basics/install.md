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

## Windows: do everything inside WSL

On Windows, every command in days 12 to 15 is typed in your **WSL terminal**
(Ubuntu, Kali, or whichever you installed), not in PowerShell and not in Git
Bash. Do not use `winget` for these tools: it installs them on the Windows
side, where your WSL terminal cannot use them properly.

First let WSL use Docker. In Docker Desktop open **Settings, Resources, WSL
integration**, switch on your distribution, and press **Apply**. Then, in the
WSL terminal:

```bash
docker version
```

You want a `Server` section, as on day 7.

## Install kubectl

**macOS**, if you have Homebrew:

```bash
brew install kubectl
```

**Windows**, in your WSL terminal: Docker Desktop put `kubectl` there when
you switched on WSL integration. There is nothing to install.

Check:

```bash
kubectl version --client
```

```
Client Version: v1.31.4
```

Your number may differ. If you later see `WARNING: version difference between
client and server`, ignore it; everything in this course still works.

## Install kind

`kind` runs a Kubernetes cluster inside Docker, which you already have.

**macOS:**

```bash
brew install kind
```

**Windows**, in your WSL terminal:

```bash
curl -fLo /tmp/kind https://github.com/kubernetes-sigs/kind/releases/download/v0.33.0/kind-linux-amd64
sudo install -m 755 /tmp/kind /usr/local/bin/kind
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

Your cluster needs a small settings file. It opens ports 80 and 443 from your
laptop into the cluster, which day 13 needs, and **it cannot be added later**
without making the cluster again. Paste this whole block:

```bash
cat > ~/kind-config.yaml <<'EOF'
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
    labels:
      ingress-ready: "true"
    extraPortMappings:
      - containerPort: 80
        hostPort: 80
      - containerPort: 443
        hostPort: 443
EOF
```

```bash
kind create cluster --name batch --config ~/kind-config.yaml
```

If it says `port is already allocated` or `address already in use`, something
else on your laptop is using port 80 or 443. Stop that program, run
`kind delete cluster --name batch`, and try again.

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

After a start, give it about a minute. The application restarts a few times
until its database is up, and answers `503` until then.

**Your notes will be gone after a stop.** The database keeps its data inside
its own container, and stopping the cluster replaces that container. Day 13
explains what is missing. Your manifests and Deployments are kept.

To remove it completely and start again:

```bash
kind delete cluster --name batch
```
