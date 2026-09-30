"""Apply Git-managed settings to DroppedNeedle's config.json before it starts.

Runs as an init container on the app image, so it uses the same Python and
`cryptography` the app does. Inputs:

- /seed/settings.json: {"seed": {...}, "enforce": {...}, "secrets": [...],
  "ensureDirectories": [...]}
- DN_SECRET_<n> env vars holding the values for settings.json "secrets"[n]
- DATA_ENC_KEY (optional) to Fernet-encrypt secrets the way the app does
"""

import json
import os
import sys
from pathlib import Path

CONFIG_PATH = Path(os.environ.get("DN_CONFIG_PATH", "/app/config/config.json"))
SETTINGS_PATH = Path("/seed/settings.json")


def deep_merge(target: dict, overrides: dict) -> dict:
    for key, value in overrides.items():
        if isinstance(value, dict) and isinstance(target.get(key), dict):
            deep_merge(target[key], value)
        else:
            target[key] = value
    return target


def encryptor():
    key = os.environ.get("DATA_ENC_KEY", "")
    if not key:
        return lambda value: value
    from cryptography.fernet import Fernet

    fernet = Fernet(key.encode())
    return lambda value: fernet.encrypt(value.encode()).decode() if value else value


def set_path(config: dict, path: str, value: str, only_if_empty: bool) -> bool:
    *parents, leaf = path.split(".")
    node = config
    for key in parents:
        child = node.get(key)
        if not isinstance(child, dict):
            child = {}
            node[key] = child
        node = child
    if only_if_empty and node.get(leaf):
        return False
    node[leaf] = value
    return True


def main() -> int:
    settings = json.loads(SETTINGS_PATH.read_text())

    # The library scanner and watcher fail on a missing root, and the app
    # does not create it.
    for directory in settings.get("ensureDirectories", []):
        Path(directory).mkdir(parents=True, exist_ok=True)
        print(f"[seed-config] ensured directory {directory}")

    if CONFIG_PATH.exists():
        config = json.loads(CONFIG_PATH.read_text() or "{}")
        if not isinstance(config, dict):
            print(f"[seed-config] {CONFIG_PATH} root is not an object; refusing to touch it")
            return 1
    else:
        config = {}

    for key, value in settings.get("seed", {}).items():
        if key not in config:
            config[key] = value
            print(f"[seed-config] seeded section {key}")

    deep_merge(config, settings.get("enforce", {}))
    for key in settings.get("enforce", {}):
        print(f"[seed-config] enforced section {key}")

    encrypt = encryptor()
    for index, secret in enumerate(settings.get("secrets", [])):
        value = os.environ.get(f"DN_SECRET_{index}", "").strip()
        if not value:
            print(f"[seed-config] secret for {secret['path']} is empty; skipping")
            continue
        # Some values come from Secrets but are stored in the clear (the OIDC
        # client_id is read without decrypting).
        stored = encrypt(value) if secret.get("encrypt", True) else value
        if set_path(config, secret["path"], stored, secret.get("mode") == "seed"):
            print(f"[seed-config] set secret {secret['path']}")

    CONFIG_PATH.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = CONFIG_PATH.with_suffix(".json.seed-tmp")
    tmp_path.write_text(json.dumps(config, indent=2))
    tmp_path.replace(CONFIG_PATH)
    return 0


if __name__ == "__main__":
    sys.exit(main())
