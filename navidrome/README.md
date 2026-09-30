# Navidrome Helm Chart

Helm chart for [Navidrome](https://www.navidrome.org) - a self-hosted music server with Subsonic and (experimental) Jellyfin APIs.

## Configuration model

Everything under `config` is rendered to `navidrome.toml` and mounted read-only; the pod rolls when it changes. Put secrets in `extraEnv` / `extraEnvFrom` as `ND_*` variables (for example `ND_PASSWORDENCRYPTIONKEY`), never in `config`.

## Single sign-on

Navidrome has no native OIDC. With `oauth2Proxy.enabled`, an oauth2-proxy sidecar authenticates browser sessions and the chart adds `ExtAuth.TrustedSources = 127.0.0.1/32` and `ExtAuth.UserHeader` so Navidrome trusts only the sidecar. Navidrome creates the user on first sign-in.

Subsonic (`/rest`) and Jellyfin (`/jellyfin`) clients cannot follow an OIDC redirect, so `oauth2Proxy.skipAuthRoutes` lets them through to Navidrome's own password auth. oauth2-proxy strips the identity headers it sets from skipped requests, so clients cannot spoof them.

Route public traffic to the `<fullname>-proxy` Service only. The plain `<fullname>` Service bypasses the proxy and is for in-cluster callers.

## Installation

```bash
helm install navidrome oci://ghcr.io/gpdl49/charts/navidrome
```

## Values

| Parameter | Default |
|-----------|---------|
| `image.repository` | `deluan/navidrome` |
| `port` | `4533` |
| `config` | `Address`, `MusicFolder: /music`, `DataFolder: /data`, `CacheFolder: /data/cache` |
| `persistence.size` | `2Gi` |
| `mediaMount.enabled` / `existingClaim` / `mountPath` / `readOnly` | `false` / `""` / `/music` / `true` |
| `oauth2Proxy.enabled` | `false` |
| `oauth2Proxy.userHeader` | `X-Forwarded-Preferred-Username` |
| `oauth2Proxy.skipAuthRoutes` | `/ping`, `/rest/`, `/jellyfin`, `/share/`, `/public/` |
