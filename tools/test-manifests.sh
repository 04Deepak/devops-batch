#!/usr/bin/env bash
# Applies the Kubernetes manifests to a real cluster and proves the app
# serves. Needs KUBECONFIG pointing at a cluster and IMAGE set to an image
# the cluster can pull; tools/with-cluster.sh sets both up.
set -u
cd "$(dirname "$0")/.."
NS="${NS:-batch-test}"
IMAGE="${IMAGE:-}"
fails=0

if [ -z "$IMAGE" ]; then echo "FAIL: set IMAGE"; exit 1; fi
if [ ! -d manifests ]; then echo "FAIL: no manifests directory"; exit 1; fi
shopt -s nullglob
files=(manifests/*.yaml)
if [ ${#files[@]} -eq 0 ]; then echo "FAIL: no manifests found"; exit 1; fi

echo "--- every manifest declares a namespace ---"
for f in "${files[@]}"; do
  # A Namespace object cannot itself live in a namespace.
  if grep -q "^kind: Namespace" "$f"; then
    echo "skip: $f is the namespace itself"
  elif grep -q "^  namespace:" "$f"; then
    echo "ok: $f is namespaced"
  else
    echo "FAIL: $f has no explicit namespace, so it will not work on the shared cluster"
    fails=$((fails + 1))
  fi
done

echo "--- apply ---"
tmp=$(mktemp -d)
for f in "${files[@]}"; do
  sed -e "s|REPLACE_WITH_YOUR_IMAGE|$IMAGE|g" -e "s|batch-student01|$NS|g" "$f" > "$tmp/$(basename "$f")"
done
# The namespace has to exist before anything that lives in it.
kubectl apply -f "$tmp/namespace.yaml" >/dev/null 2>&1
if ! kubectl apply -f "$tmp" >/dev/null 2>&1; then
  echo "FAIL: kubectl apply failed"
  kubectl apply -f "$tmp" 2>&1 | tail -5
  rm -rf "$tmp"
  exit 1
fi
echo "ok: applied"

echo "--- pod becomes Ready ---"
if kubectl -n "$NS" wait --for=condition=available --timeout=150s deployment/notes >/dev/null 2>&1; then
  echo "ok: deployment available"
else
  echo "FAIL: deployment did not become available"
  kubectl -n "$NS" get pods 2>&1 | tail -5
  kubectl -n "$NS" describe pod -l app=notes 2>&1 | tail -15
  fails=$((fails + 1))
fi

echo "--- the app answers /health through the cluster ---"
health=$(kubectl -n "$NS" run curl-probe-$RANDOM --rm -i --restart=Never \
  --image=curlimages/curl:latest --quiet -- \
  -s --max-time 5 "http://$(kubectl -n "$NS" get pod -l app=notes -o jsonpath='{.items[0].status.podIP}'):8080/health" 2>/dev/null)
if echo "$health" | grep -q '"status":"ok"'; then
  echo "ok: /health returned $health"
else
  echo "FAIL: /health returned '$health'"
  kubectl -n "$NS" logs -l app=notes --all-containers --tail=15 2>&1
  fails=$((fails + 1))
fi

rm -rf "$tmp"
echo "==="
if [ "$fails" -eq 0 ]; then echo "MANIFEST TESTS PASS"; exit 0; fi
echo "MANIFEST TESTS FAILED: $fails"; exit 1
