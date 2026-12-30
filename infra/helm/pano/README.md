# pano chart

## Secrets

For production, all pano secrets live in OpenBao (`bao.mesh.nycmesh.net`) under
`kv/prod3/pano`

The `openbao-agent-injector` admission webhook already running in the cluster
attaches an OpenBao agent to any pod carrying the `vault.hashicorp.com/*`
annotations, and renders each key into a file at `/vault/secrets/<KEY>` before
the container starts. `src/settings.py` reads those files and falls back to the
environment for local dev.

Configuring for production deployment:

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
