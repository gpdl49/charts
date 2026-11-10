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
helm install sonarr oci://ghcr.io/gpdl49/charts/sonarr
```

### External PostgreSQL

```bash
helm install sonarr oci://ghcr.io/gpdl49/charts/sonarr \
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
helm install sonarr oci://ghcr.io/gpdl49/charts/sonarr \
  --set database.mode=cnpgExisting \
  --set database.cnpgExisting.host=servarr-pg-pooler.default.svc.cluster.local \
  --set database.cnpgExisting.existingSecret=servarr-pg-app \
  --set database.cnpgExisting.createDatabases=true
```

### Bitnami PostgreSQL (bundled)

```bash
helm install sonarr oci://ghcr.io/gpdl49/charts/sonarr \
  --set database.mode=postgresBitnami \
  --set database.postgresBitnami.enabled=true \
  --set database.postgresBitnami.auth.password=your-password
```

## Configuration

`config.xml` is owned by the app and stays writable. The `config.*` values below
are passed as `SONARR__SECTION__KEY` env vars, which the app reads ahead of the file,
so they are enforced on every start. `config.apiKey` (or `config.apiKeySecret`)
is required: without it the app would generate a new key.

Key values (see [values.yaml](values.yaml)):

| Parameter | Description | Default |
|-----------|-------------|---------|
| `config.port` | Application port | `8989` |
| `config.apiKey` | API key (auto-generated if empty) | `""` |
| `config.instanceName` | Instance display name | `Sonarr` |
| `waitForPostgres.image` | Init container that waits for Postgres (non-sqlite modes) | `postgres:16.15-alpine@sha256:…` |
| `mediaMount.enabled` | Mount media volume | `false` |
| `ingress.enabled` | Create Ingress | `false` |

Templates come from the [servarr-common](../servarr-common/) library chart.
