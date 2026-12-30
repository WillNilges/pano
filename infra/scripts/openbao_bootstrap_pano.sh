#!/usr/bin/env bash
# Bootstrap OpenBao so the pano helm chart can pull its secrets from OpenBao.
#
# Creates/updates:
#   kv/<cluster>/pano                        KV v2 secret (PG_CONN, GARAGE_*, MESHDB_*, GOOGLE_*, ...)
#   policy/<cluster>-pano                    read-only policy on that path
#   auth/kubernetes/role/<cluster>-pano      role bound to the pano ServiceAccount
#
#   BAO_ADDR=https://bao.mesh.nycmesh.net BAO_TOKEN=<admin> \
#     ./infra/scripts/openbao_bootstrap_pano.sh prod3
#
# Optional: populate the KV from an env file (KEY=VALUE per line, # comments ok)
#   ./infra/scripts/openbao_bootstrap_pano.sh prod3 --from-env .env
#
# Re-running is safe: the policy and role are overwritten, existing KV values are
# left alone unless --from-env is given.

set -euo pipefail

CLUSTER="${1:-prod3}"
BAO_ADDR="${BAO_ADDR:-https://bao.mesh.nycmesh.net}"
export BAO_ADDR

SERVICE_ACCOUNT="${PANO_SERVICE_ACCOUNT:-pano}"
NAMESPACE="${PANO_NAMESPACE:-pano}"

FROM_ENV=""
shift || true
while [[ $# -gt 0 ]]; do
  case "$1" in
    --from-env) FROM_ENV="$2"; shift 2 ;;
    *) echo "unknown argument: $1" >&2; exit 1 ;;
  esac
done

ROLE="${CLUSTER}-pano"
KV_MOUNT="kv"
KV_PATH="${CLUSTER}/pano"

echo "== OpenBao at ${BAO_ADDR}"
bao status | sed -n '1,6p'

if [[ -n "$FROM_ENV" ]]; then
  args=()
  while IFS= read -r line; do
    [[ -z "$line" || "${line:0:1}" == "#" ]] && continue
    args+=("$line")
  done < "$FROM_ENV"
  echo "== writing ${KV_PATH} from ${FROM_ENV} (${#args[@]} keys)"
  bao kv put -mount="$KV_MOUNT" "$KV_PATH" "${args[@]}"
elif ! bao kv get -mount="$KV_MOUNT" "$KV_PATH" >/dev/null 2>&1; then
  echo "== ${KV_PATH} does not exist yet; run with --from-env <file> to populate it" >&2
  exit 1
else
  echo "== ${KV_PATH} exists, leaving values untouched"
fi

echo "== policy ${ROLE}"
bao policy write "$ROLE" - <<EOF
path "${KV_MOUNT}/data/${KV_PATH}"
{
    capabilities = ["read"]
}

path "${KV_MOUNT}/metadata/${KV_PATH}"
{
    capabilities = ["read"]
}
EOF

# Kubernetes auth must exist for the injector to work. Its config is written
# from inside the openbao pod so the pod's own ServiceAccount is the
# TokenReview reviewer (no long-lived reviewer JWT to store).
if ! bao read auth/kubernetes/config >/dev/null 2>&1; then
  echo "== enabling kubernetes auth via the openbao pod"
  bao auth enable kubernetes
  kubectl --context "${KUBE_CONTEXT:-prod3}" exec -n openbao openbao-0 -- /bin/sh -c \
    "BAO_TOKEN='$BAO_TOKEN' bao write auth/kubernetes/config kubernetes_host=\"https://\$KUBERNETES_SERVICE_HOST:\$KUBERNETES_SERVICE_PORT\""
fi

echo "== kubernetes auth role ${ROLE} (bound to SA '${SERVICE_ACCOUNT}' in namespace '${NAMESPACE}')"
bao write "auth/kubernetes/role/${ROLE}" \
  bound_service_account_names="$SERVICE_ACCOUNT" \
  bound_service_account_namespaces="$NAMESPACE" \
  policies="$ROLE" \
  ttl=1h

echo "== verify"
if command -v jq >/dev/null 2>&1; then
  bao kv get -format=json -mount="$KV_MOUNT" "$KV_PATH" | jq -r '.data.data | keys[]'
else
  bao kv get -mount="$KV_MOUNT" "$KV_PATH" | sed -n '/Data/,$p'
fi
bao policy read "$ROLE"
bao read "auth/kubernetes/role/${ROLE}"

cat <<EOF

Next: helm --namespace pano upgrade --install pano -f infra/helm/pano/values-prod3.yaml infra/helm/pano
Then: kubectl -n pano exec deploy/pano -- ls /vault/secrets
EOF
