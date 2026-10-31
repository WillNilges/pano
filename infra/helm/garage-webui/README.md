# garage-webui

A Helm chart for [Garage Web UI](https://github.com/khairul169/garage-webui), a web interface for [Garage](https://garagehq.deuxfleurs.fr/) Object Storage Service.

## Prerequisites

- Kubernetes 1.19+
- Helm 3.0+

## Installing the Chart

To install the chart with the release name `garage-webui`:

```bash
helm install garage-webui ./garage-webui -f secrets.yaml
```

## Configuration

The following table lists the configurable parameters of the garage-webui chart and their default values.

| Parameter | Description | Default |
|-----------|-------------|---------|
| `replicaCount` | Number of replicas | `1` |
| `image.repository` | Image repository | `khairul169/garage-webui` |
| `image.tag` | Image tag | `1.1.0` |
| `image.pullPolicy` | Image pull policy | `IfNotPresent` |
| `service.type` | Service type | `ClusterIP` |
| `service.port` | Service port | `3909` |
| `ingress.enabled` | Enable ingress | `true` |
| `ingress.className` | Ingress class name | `traefik` |
| `garage.apiBaseUrl` | Garage admin API URL | `http://garage:3903` |
| `garage.s3EndpointUrl` | Garage S3 endpoint URL | `http://garage:3900` |
| `garage.s3Region` | S3 region | `garage` |
| `garage.adminApiKey` | Admin API key | `""` |
| `garage.configPath` | Path to garage.toml | `/etc/garage.toml` |
| `garage.basePath` | Base path prefix | `""` |
| `garage.authUserPass` | Auth user (username:password_hash) | `""` |
| `resources.limits.cpu` | CPU limits | `500m` |
| `resources.limits.memory` | Memory limits | `512Mi` |

## Authentication

To enable authentication, set the `garage.authUserPass` value using the format `username:password_hash`. Generate the hash using:

```bash
htpasswd -nbBC 10 "YOUR_USERNAME" "YOUR_PASSWORD"
```

## Example Configuration

Create a `secrets.yaml` file:

```yaml
garage:
  apiBaseUrl: "http://garage:3903"
  s3EndpointUrl: "http://garage:3900"
  s3Region: "garage"
  adminApiKey: "your-admin-key-here"
  authUserPass: "admin:$2y$10$DSTi9o..."

ingress:
  enabled: true
  className: "traefik"
  hosts:
    - host: garage-webui.your-domain.com
      paths:
        - path: /
          pathType: Prefix
  tls:
    - secretName: garage-webui-tls
      hosts:
        - garage-webui.your-domain.com
```

## Upgrading

```bash
helm upgrade garage-webui ./garage-webui -f secrets.yaml
```
