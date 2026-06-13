# Sonarr Helm Chart

Helm chart for [Sonarr](https://sonarr.tv) - PVR for Usenet and BitTorrent users.

## Database Modes

The chart supports four database backends:

| Mode | Description |
|------|-------------|
| `sqlite` | Default. Uses local SQLite in `/config` |
| `postgresExternal` | Connect to an existing PostgreSQL instance |
| `cnpgExisting` | Connect to an existing CloudNativePG cluster/pooler |
| `postgresBitnami` | Install Bitnami PostgreSQL as a subchart |

## Installation

### SQLite (default)

```bash
helm install sonarr oci://ghcr.io/vidurb/charts/sonarr
```

### External PostgreSQL

```bash
helm install sonarr oci://ghcr.io/vidurb/charts/sonarr \
  --set database.mode=postgresExternal \
  --set database.postgresExternal.host=postgres.example.com \
  --set database.postgresExternal.existingSecret=sonarr-db-secret
```

Create the secret with keys `username`, `password`, and optionally `port`:

```bash
kubectl create secret generic sonarr-db-secret \
  --from-literal=username=sonarr \
  --from-literal=password=secret \
  --from-literal=port=5432
```

### Existing CNPG Cluster

```bash
helm install sonarr oci://ghcr.io/vidurb/charts/sonarr \
  --set database.mode=cnpgExisting \
  --set database.cnpgExisting.host=servarr-pg-pooler.default.svc.cluster.local \
  --set database.cnpgExisting.existingSecret=servarr-pg-app \
  --set database.cnpgExisting.createDatabases=true
```

### Bitnami PostgreSQL (bundled)

```bash
helm install sonarr oci://ghcr.io/vidurb/charts/sonarr \
  --set database.mode=postgresBitnami \
  --set database.postgresBitnami.enabled=true \
  --set database.postgresBitnami.auth.password=your-password
```

## Configuration

Key values (see [values.yaml](values.yaml)):

| Parameter | Description | Default |
|-----------|-------------|---------|
| `config.port` | Application port | `8989` |
| `config.apiKey` | API key (auto-generated if empty) | `""` |
| `config.instanceName` | Instance display name | `Sonarr` |
| `mediaMount.enabled` | Mount media volume | `false` |
| `ingress.enabled` | Create Ingress | `false` |

## Migration from Existing Manifests

If migrating from the raw manifests in `clusters/centerpoint/media-system/sonarr/`:

1. Set `database.mode=cnpgExisting` and reference your existing `servarr-pg-app` secret
2. Set `mediaMount.enabled=true` and `mediaMount.existingClaim=media-nfs`
3. Configure ingress with your host and TLS
