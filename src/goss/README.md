
# Goss (goss)

Install Goss, a YAML-based tool for validating servers and containers

## Example Usage

```json
"features": {
    "ghcr.io/koichirok/devcontainer-features/goss:0": {}
}
```

## Options

| Options Id | Description | Type | Default Value |
|-----|-----|-----|-----|
| version | Goss release version to install, such as '0.4.9' or 'v0.4.9', or 'latest' to install the latest release | string | latest |
| installDgoss | Install dgoss, the Docker/Podman wrapper; its container runtime must be provided externally | boolean | true |
| installDcgoss | Install dcgoss, the Docker Compose wrapper; its container runtime must be provided externally | boolean | false |

Installs Goss, a YAML-based serverspec-like tool for validating systems and containers.

## OS and Architecture Support

Linux architecture availability depends on the Goss version. Published stable releases provide:

- v0.4.10 and later support x86_64, arm64, armv6, i386, ppc64le, and s390x.
- v0.4.6 through v0.4.9 support amd64, arm64, arm, 386, and s390x.
- v0.3.18 through v0.4.4 provide amd64, arm64, arm, and 386 binaries.
- v0.3.5 through v0.3.16 provide amd64, arm, and 386 binaries.
- v0.0.22 through v0.3.4 provide amd64 and 386 binaries; v0.0.6 through v0.0.21 provide amd64 only.

The older `arm` binaries do not all specify an ARM instruction-set baseline in their embedded metadata. For example, those in v0.3.21 through v0.4.4 specify `GOARM=5`; compatibility with a particular ARM device depends on the release and hardware. ppc64le requires v0.4.10 or later. If a pinned release does not provide an asset for the current architecture, installation fails.

The amd64 binaries in v0.0.6 through v0.0.20 are dynamically linked against glibc and require the glibc runtime. They do not run on a standard musl-only Alpine image without a compatible glibc runtime.

## Wrapper Options and Prerequisites

`dgoss` is enabled by default; `dcgoss` is disabled by default. Enabling either wrapper provides Bash. `dgoss` requires Docker or Podman; `dcgoss` requires Docker Compose.

The wrappers are installed from the source tree of the selected Goss release. `dgoss` is available starting with v0.3.1, and `dcgoss` starting with v0.3.7. When installing an older release without `dgoss`, set `installDgoss` to `false`. Enabling a wrapper that the selected release does not provide causes installation to fail.


---

_Note: This file was auto-generated from the [devcontainer-feature.json](https://github.com/koichirok/devcontainer-features/blob/main/src/goss/devcontainer-feature.json).  Add additional notes to a `NOTES.md`._
