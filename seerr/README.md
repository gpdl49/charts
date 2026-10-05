# Seerr Helm Chart

Helm chart for [Seerr](https://github.com/seerr-team/seerr): media requests for Plex, Jellyfin and Emby. Started from the upstream `seerr-chart` (via the `vidurb/seerr` fork, chart 3.10.0) without ingress, HTTPRoute and tests; routing lives in the cluster manifests.

## Configuration model

Seerr keeps its configuration in `/app/config/settings.json` and rewrites it from the UI. With `settings.management: helm`, an `apply-settings` init container (running the app image's Node) merges Git-managed settings into that file before each start:

| Value | Behaviour |
|-------|-----------|
| `settings.data` | Partial `settings.json`, deep-merged. Only the keys listed change; everything else on the volume is kept. Arrays replace the live array, except `oidc.providers`, which is merged on `slug`. Rendered into a ConfigMap, so no secrets. |
| `settings.secretRefs` | `{path, secret, key}`. Each becomes a non-optional `secretKeyRef` env var on the init container, so a missing Secret or key stops the pod from starting. The init container also refuses an empty value. `path` is dot-separated; `name[field=value]` picks an array element by field, `name[0]` by index. |
| `settings.reloadOnSecretChange` | Adds `secret.reloader.stakater.com/reload` for every Secret in `secretRefs`, so Reloader rolls the pod when one rotates. |

The pod template carries a checksum of the settings ConfigMap, so a change to `settings.data` or `secretRefs` rolls the pod. On a brand new volume the merge base is `files/settings-defaults.json`. `settings.json` is replaced atomically (temp file, fsync, rename).

Example:

```yaml
settings:
  management: helm
  data:
    oidcLogin: true
    oidc:
      providers:
        - { slug: zitadel, name: Example, issuerUrl: https://id.example.com, newUserLogin: true }
  secretRefs:
    - { path: "oidc.providers[slug=zitadel].clientId", secret: seerr-oidc, key: client_id }
    - { path: "oidc.providers[slug=zitadel].clientSecret", secret: seerr-oidc, key: client_secret }
```

Test the merge script locally with `node files/merge-settings.js <settings.json> <defaults.json> <overrides.json> <secrets.json>`.

## Renaming

The StatefulSet selector uses `app.kubernetes.io/name` (`nameOverride`) and the PVC is `<fullname>-config`. Changing `nameOverride` or `fullnameOverride` on an existing release fails the upgrade or orphans the config volume.
