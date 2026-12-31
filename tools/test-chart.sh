#!/usr/bin/env bash
# Checks the Helm chart without needing helm on the host: it runs in a
# container. With a cluster available it also installs the chart and proves
# the installed stack serves /health, then uninstalls.
set -u
cd "$(dirname "$0")/.."
fails=0
NS="${NS:-helm-suite-test}"
KUBEDIR="$HOME/.batch-kube"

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

helm() {
  docker run --rm --network host -v "$KUBEDIR:/kube" -v "$PWD:/w" -w /w \
    alpine/helm:3.16.3 --kubeconfig /kube/config "$@" 2>&1 \
    | grep -v "WARNING: Kubernetes configuration"
}

if [ ! -d chart ]; then
  echo "FAIL: no chart directory"
  exit 1
fi

echo "--- helm lint ---"
if helm lint ./chart | grep -q "0 chart(s) failed"; then
  echo "ok: chart lints"
else
  echo "FAIL: helm lint"
  helm lint ./chart | tail -5
  fails=$((fails + 1))
fi

echo "--- the chart renders the same objects as the manifests ---"
rendered=$(helm template notes ./chart)
for kind in ConfigMap Secret Service Deployment Ingress; do
  if echo "$rendered" | grep -q "^kind: $kind"; then
    echo "ok: renders a $kind"
  else
    echo "FAIL: the chart renders no $kind"
    fails=$((fails + 1))
  fi
done

# Helm places objects in the namespace given on the command line. A template
# that hardcodes one fights the tool.
if echo "$rendered" | grep -qE "^  namespace:"; then
  echo "FAIL: a template hardcodes a namespace"
  fails=$((fails + 1))
else
  echo "ok: no template hardcodes a namespace"
fi

# The application must reach the database by its Service name, which carries
# the release name. Pointing at a bare "db" is the day's commonest mistake.
if echo "$rendered" | grep -q "@notes-db:5432"; then
  echo "ok: DATABASE_URL points at the database Service"
else
  echo "FAIL: DATABASE_URL does not name the release's database Service"
  echo "$rendered" | grep -i "database_url" -A1 | head -4
  fails=$((fails + 1))
fi

echo "--- the ingress switch works both ways ---"
on=$(echo "$rendered" | grep -c "^kind: Ingress")
off=$(helm template notes ./chart --set ingress.enabled=false | grep -c "^kind: Ingress")
if [ "$on" = "1" ] && [ "$off" = "0" ]; then
  echo "ok: ingress.enabled turns the Ingress on and off"
else
  echo "FAIL: ingress toggle is wrong (on=$on off=$off)"
  fails=$((fails + 1))
fi

if kubectl get nodes >/dev/null 2>&1 && [ -f "$KUBEDIR/config" ]; then
  echo "--- helm install, then does it serve? ---"
  helm uninstall notes -n "$NS" >/dev/null 2>&1
  kubectl delete namespace "$NS" --wait=false >/dev/null 2>&1
  kubectl wait --for=delete "namespace/$NS" --timeout=120s >/dev/null 2>&1
  helm install notes ./chart -n "$NS" --create-namespace \
    --set image.repository=docker.io/library/notes --set image.tag=test \
    --set postgres.password=suite-test >/dev/null
  if kubectl -n "$NS" wait --for=condition=available --timeout=180s \
      deployment/notes deployment/notes-db >/dev/null 2>&1; then
    health=$(probe "http://notes.$NS.svc.cluster.local/health")
    if echo "$health" | grep -q '"status":"ok"'; then
      echo "ok: the installed chart serves /health"
    else
      echo "FAIL: the installed chart does not serve: $health"
      fails=$((fails + 1))
    fi
  else
    echo "FAIL: the installed deployments never became available"
    kubectl -n "$NS" get pods 2>&1 | tail -4
    fails=$((fails + 1))
  fi
  helm uninstall notes -n "$NS" >/dev/null 2>&1
  kubectl delete namespace "$NS" --wait=false >/dev/null 2>&1
else
  echo "skip: no cluster, so the chart was rendered but not installed"
fi

echo "==="
if [ "$fails" -eq 0 ]; then
  echo "CHART TESTS PASS"
else
  echo "CHART TESTS FAIL: $fails"
  exit 1
fi
