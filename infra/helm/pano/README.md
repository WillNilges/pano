# pano chart

## Secrets

All pano secrets live in OpenBao (`bao.mesh.nycmesh.net`) under `kv/prod3/pano`
— not in this chart, not in CI, and not in a Kubernetes Secret.

The `openbao-agent-injector` admission webhook already running in the cluster
attaches an OpenBao agent to any pod carrying the `vault.hashicorp.com/*`
annotations, and renders each key into a file at `/vault/secrets/<KEY>` before
the container starts. `src/settings.py` reads those files and falls back to the
environment for local dev.

One-time bootstrap (needs an OpenBao token that can write secrets/policies/roles):

```bash
BAO_ADDR=https://bao.mesh.nycmesh.net BAO_TOKEN=<admin> \
  ./infra/scripts/openbao_bootstrap_pano.sh prod3 --from-env .env
```

That creates/updates:

- `kv/prod3/pano` — the secret itself (12 keys, named exactly like the env vars
  the app reads)
- `prod3-pano` policy — read on `kv/data/prod3/pano` and `kv/metadata/prod3/pano`
  (both are required for a KV v2 read)
- `auth/kubernetes/role/prod3-pano` — bound to ServiceAccount `pano` in
  namespace `pano`, which is why `serviceAccount.name` is pinned in values.yaml

## Deploy

```bash
helm --namespace pano upgrade --install pano \
  -f infra/helm/pano/values-prod3.yaml infra/helm/pano
```

Verify:

```bash
kubectl -n pano exec deploy/pano -- ls /vault/secrets
kubectl -n pano exec deploy/pano -- cat /vault/secrets/PG_CONN
```

## Gotchas

- **Fails closed.** If OpenBao is unreachable or the role/policy is wrong, the
  agent init container errors and the app container never starts. Read the error
  from `kubectl describe pod`.
- **Restart after rotation.** The agent re-renders the files periodically, but
  `settings.py` reads them at import time:
  `kubectl -n pano rollout restart deployment/pano` (and the cronjob picks up the
  new values on its next run).
- **The injector writes files only.** There is no env-var injection, which is why
  the app has `settings.secret()` instead of `os.environ[...]`.
- **You cannot mount the injected volume yourself** — the webhook adds the
  emptyDir at admission time, so Helm would validate against a volume that does
  not exist yet.
- `openbao.enabled` defaults to `false` so dev3/prod1 keep using the legacy
  in-chart Secret until they are migrated.
