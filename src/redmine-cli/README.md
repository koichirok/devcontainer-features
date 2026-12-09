
# Redmine CLI (with persistence) (redmine-cli)

Install Redmine CLI and persist its configuration in a mounted volume

## Example Usage

```json
"features": {
    "ghcr.io/koichirok/devcontainer-features/redmine-cli:0": {}
}
```

## Options

| Options Id | Description | Type | Default Value |
|-----|-----|-----|-----|
| version | Redmine CLI release version to install, such as '2.20.3' or 'v2.20.3', or 'latest' | string | latest |

Installs [`redmine`](https://github.com/aarondpn/redmine-cli) from the upstream releases and persists its default configuration in a mounted volume so that it survives container rebuilds.

## Example

```json
{
  "features": {
    "ghcr.io/koichirok/devcontainer-features/redmine-cli:0": {
      "version": "2.20.3"
    }
  }
}
```

The `version` option defaults to `latest`. Set it to a release version to install a specific version instead.

## OS and Architecture Support

Linux: amd64 and arm64. The selected upstream release must provide the appropriate archive and checksum.

## Configuration Persistence

The feature links `$HOME/.redmine-cli.yaml` to `/dc/redmine-cli/.redmine-cli.yaml`. The `/dc/redmine-cli` directory is backed by the `${devcontainerId}-redmine-cli` volume, preserving the default configuration across container rebuilds.

When the volume has no configuration, an existing regular configuration file in the user's home directory is migrated to it. If both locations contain a configuration, the volume takes precedence: the existing home-directory file is backed up without being overwritten, and a warning is emitted. The volume directory and configuration file are restricted to protect their contents; initialization fails if the required permissions cannot be set.

An explicit `--config` path overrides the default path and is outside this feature's persistence scope. Older CLI versions may not preserve the symbolic link when writing configuration; check the link after changing settings when using an older release.

## Credentials

Configuration may contain API keys in plaintext, including in backups. Protect the volume and any backups accordingly. The CLI can optionally use the system keyring, but the keyring itself is not persisted by this volume.


---

_Note: This file was auto-generated from the [devcontainer-feature.json](https://github.com/koichirok/devcontainer-features/blob/main/src/redmine-cli/devcontainer-feature.json).  Add additional notes to a `NOTES.md`._
