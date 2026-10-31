# Postgres

"It's webscale!"

Fill out secrets.yaml

```
kubectl create ns postgres
helm --kubeconfig ~/.kube/config-prod3 --namespace postgres upgrade --install postgres -f postgres/secrets.yaml postgres
```
