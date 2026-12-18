#!/usr/bin/env bash
# Starts a throwaway k3s cluster in Docker, imports the app image into it,
# and runs the manifest tests against it. No host installs: kubectl is the
# only tool needed and the kubeconfig lives in a temp directory.
set -u
cd "$(dirname "$0")/.."
KUBEDIR="${TMPDIR:-/tmp}/batch-kube"
export KUBECONFIG="$KUBEDIR/config"

if ! command -v kubectl >/dev/null 2>&1; then
  echo "skip: kubectl not installed"
  exit 0
fi

if ! docker ps --format '{{.Names}}' | grep -q '^k3s$'; then
  echo "--- starting k3s ---"
  mkdir -p "$KUBEDIR"
  docker rm -f k3s >/dev/null 2>&1
  # The API port is published rather than shared through --network host:
  # Docker Desktop stopped exposing host-networked ports to macOS, so the
  # host's kubectl could reach nothing and every run failed with "no cluster".
  docker run -d --name k3s --privileged -p 6443:6443 \
    -e K3S_KUBECONFIG_MODE=644 rancher/k3s:v1.31.4-k3s1 \
    server --disable traefik --disable metrics-server >/dev/null
  for _ in $(seq 1 60); do
    docker cp k3s:/etc/rancher/k3s/k3s.yaml "$KUBEDIR/config" >/dev/null 2>&1 \
      && kubectl get nodes >/dev/null 2>&1 && break
    sleep 2
  done
fi

# The container may already be running from an earlier run, in which case
# the kubeconfig still has to be fetched into this temp directory.
if ! kubectl get nodes >/dev/null 2>&1; then
  mkdir -p "$KUBEDIR"
  for _ in $(seq 1 30); do
    docker cp k3s:/etc/rancher/k3s/k3s.yaml "$KUBEDIR/config" >/dev/null 2>&1 \
      && kubectl get nodes >/dev/null 2>&1 && break
    sleep 2
  done
fi

kubectl get nodes >/dev/null 2>&1 || { echo "FAIL: no cluster"; exit 1; }

echo "--- importing the app image ---"
docker build -q -t notes:test app/ >/dev/null
docker save notes:test -o "$KUBEDIR/notes.tar"
docker cp "$KUBEDIR/notes.tar" k3s:/tmp/notes.tar >/dev/null
docker exec k3s ctr images import /tmp/notes.tar >/dev/null 2>&1

# Helm reads the kubeconfig from a container, which cannot see the temp
# directory, so keep a copy somewhere Docker shares.
mkdir -p "$HOME/.batch-kube"
cp "$KUBEDIR/config" "$HOME/.batch-kube/config"

rc=0
IMAGE=docker.io/library/notes:test NS="${NS:-batch-test}" bash tools/test-manifests.sh || rc=1
if [ -d chart ]; then
  bash tools/test-chart.sh || rc=1
fi
exit $rc
