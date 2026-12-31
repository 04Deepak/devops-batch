#!/usr/bin/env bash
# Applies the Kubernetes manifests to a real cluster and proves the app
# serves. Needs KUBECONFIG pointing at a cluster and IMAGE set to an image
# the cluster can pull; tools/with-cluster.sh sets both up.
set -u
cd "$(dirname "$0")/.."
NS="${NS:-batch-test}"
IMAGE="${IMAGE:-}"
fails=0

# Runs curl in a throwaway Pod and prints what it said. The output is read
# from the Pod's logs once it has finished: `kubectl run --rm -i` loses it
# whenever curl exits before kubectl has attached.
probe() {
  local pod="curl-probe-$RANDOM"
  kubectl -n "$NS" run "$pod" --restart=Never --image=curlimages/curl:latest \
    -- -s --max-time 10 "$1" >/dev/null 2>&1
  kubectl -n "$NS" wait --for=jsonpath='{.status.phase}'=Succeeded \
    "pod/$pod" --timeout=60s >/dev/null 2>&1
  kubectl -n "$NS" logs "$pod" 2>/dev/null
  kubectl -n "$NS" delete pod "$pod" --wait=false >/dev/null 2>&1
}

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
  sed -e "s|REPLACE_WITH_YOUR_IMAGE|$IMAGE|g" \
      -e "s|batch-student01|$NS|g" \
      -e "s|student01.notes.local|$NS.notes.local|g" "$f" > "$tmp/$(basename "$f")"
done
# Students copy secret.example.yaml to secret.yaml and change the password;
# the example itself is never applied.
if [ -f "$tmp/secret.example.yaml" ]; then
  sed 's|change-me-before-you-apply-this|test-only-password|' \
    "$tmp/secret.example.yaml" > "$tmp/secret.yaml"
  rm -f "$tmp/secret.example.yaml"
fi
# Start from an empty namespace. A database Pod left over from an earlier run
# still has the password from that run baked into its data directory, because
# Postgres only reads POSTGRES_PASSWORD when it initialises an empty one.
kubectl delete namespace "$NS" --wait=false >/dev/null 2>&1
kubectl wait --for=delete "namespace/$NS" --timeout=150s >/dev/null 2>&1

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
deps=$(kubectl -n "$NS" get deployments -o name 2>/dev/null | tr '\n' ' ')
if kubectl -n "$NS" wait --for=condition=available --timeout=180s $deps >/dev/null 2>&1; then
  echo "ok: deployments available ($deps)"
else
  echo "FAIL: deployment did not become available"
  kubectl -n "$NS" get pods 2>&1 | tail -5
  kubectl -n "$NS" describe pod -l app=notes 2>&1 | tail -15
  fails=$((fails + 1))
fi

echo "--- the Service has endpoints ---"
if [ -n "$(kubectl -n "$NS" get endpoints notes -o jsonpath='{.subsets[*].addresses[*].ip}' 2>/dev/null)" ]; then
  echo "ok: the notes Service has endpoints"
else
  echo "FAIL: the notes Service has no endpoints, so its selector matches no Pod"
  kubectl -n "$NS" get endpoints 2>&1 | tail -3
  fails=$((fails + 1))
fi

echo "--- the app answers /health through the cluster ---"
target="http://notes.$NS.svc.cluster.local/health"
kubectl -n "$NS" get svc notes >/dev/null 2>&1 || \
  target="http://$(kubectl -n "$NS" get pod -l app=notes -o jsonpath='{.items[0].status.podIP}'):8080/health"
health=$(probe "$target")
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
