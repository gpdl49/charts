# DroppedNeedle Helm Chart

Helm chart for [DroppedNeedle](https://www.droppedneedle.com): music request, discovery and download engine with its own library, player and Subsonic/Jellyfin APIs.

## Configuration model

Upstream, DroppedNeedle is configured only through its web UI. Every setting lives in `/app/config/config.json`, which the app rewrites itself. This chart adds a `seed-config` init container that runs the app image's own Python and applies Git-managed settings to that file before each start:

| Value | Behaviour |
|-------|-----------|
| `settings.seed` | Top-level sections written only when absent. Use this for sections the app migrates on first read. For example, `library_settings.library_paths` becomes UUID-keyed `library_roots`. Also use it for anything that should stay editable in the UI. |
| `settings.enforce` | Deep-merged on every start. Git wins for the keys listed; unlisted keys are kept. |
| `secretSettings` | `{path, secretName, secretKey, mode, encrypt}`. The value goes to a dot-separated `path` and is Fernet-encrypted with `DATA_ENC_KEY`, the same way the app stores it. Set `encrypt: false` for values the app keeps in the clear, such as `oidc_settings.client_id`. `mode: seed` only fills an empty value. |
| `ensureDirectories` | Absolute paths created before start. The app does not create its library roots. |

Section and key names follow `backend/api/v1/schemas/settings.py` and `backend/services/preferences_service.py` in the pinned app version. Re-check them when bumping the major version.

Example:

```yaml
settings:
  enforce:
    usenet_search_backend: prowlarr
    oidc_settings: { enabled: true, issuer: https://id.example.com, client_id: abc, redirect_uri: https://dn.example.com/api/v1/auth/oidc/callback }
    prowlarr: { enabled: true, url: http://prowlarr }
secretSettings:
  - { path: oidc_settings.client_secret, secretName: dn-oidc, secretKey: client_secret }
  - { path: prowlarr.api_key, secretName: prowlarr, secretKey: api_key }
```

## DATA_ENC_KEY

Set `dataEncKey.secretName` to a Secret with a Fernet key (`python -c 'from cryptography.fernet import Fernet; print(Fernet.generate_key().decode())'`). The init container and the app share it. Do not change it once data exists: values encrypted under the old key stop decrypting, and the app then treats the ciphertext as plaintext.

## Storage

One PVC (`persistence`) holds `config`, `cache` (including `library.db`), `plugins` and `imports` by subPath. SQLite needs a filesystem with working locks, so don't put this PVC on NFS.

`mediaMount` mounts the media share. Mount the common parent of the library and the download client's completed directory so imports are renames, not copies. `importsSubPath` puts drag-in imports on that share too.

## Values

| Parameter | Default |
|-----------|---------|
| `image.repository` | `docker.io/droppedneedle/droppedneedle` |
| `port` | `8688` |
| `persistence.size` | `5Gi` |
| `mediaMount.enabled` / `mountPath` | `false` / `/data` |
| `podSecurityContext.runAsUser` | `65534` |
| `probes.startup.failureThreshold` | `60` (10 minutes for migrations) |
