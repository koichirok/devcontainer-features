#!/bin/sh
set -e

FEATURE_ID="redmine-cli"
LIFECYCLE_SCRIPTS_DIR="/usr/local/share/devcontainer-features/${FEATURE_ID}/scripts"

fatal() {
    echo "$1" >&2
    exit 1
}

if [ -z "${_REMOTE_USER:-}" ]; then
    fatal "_REMOTE_USER is not set"
fi

if ! id -u "$_REMOTE_USER" >/dev/null 2>&1; then
    fatal "User '$_REMOTE_USER' does not exist"
fi

if [ -z "${_REMOTE_USER_HOME:-}" ]; then
    fatal "_REMOTE_USER_HOME is not set"
fi

ensure_dependencies() {
    if command -v curl >/dev/null 2>&1 && command -v sha256sum >/dev/null 2>&1; then
        return
    fi

    echo "Installing required packages curl, ca-certificates, and coreutils..."
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update
        apt-get install -y --no-install-recommends curl ca-certificates coreutils
        rm -rf /var/lib/apt/lists/*
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache curl ca-certificates coreutils
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y curl ca-certificates coreutils
    elif command -v yum >/dev/null 2>&1; then
        yum install -y curl ca-certificates coreutils
    else
        fatal "Cannot install required packages curl and sha256sum: no supported package manager found"
    fi

    command -v curl >/dev/null 2>&1 || fatal "curl installation failed"
    command -v sha256sum >/dev/null 2>&1 || fatal "sha256sum installation failed"
}

install_redmine_cli() {
    ensure_dependencies

    version=${VERSION:-latest}
    system=$(uname -s)
    machine=$(uname -m)

    if [ "$system" != "Linux" ]; then
        fatal "Unsupported operating system: $system (Redmine CLI feature requires Linux)"
    fi

    case "$machine" in
        x86_64|amd64) architecture=amd64;;
        aarch64|arm64) architecture=arm64;;
        *) fatal "Unsupported architecture: $machine (supported: amd64, arm64)";;
    esac

    if [ "$version" = "latest" ]; then
        echo "Resolving latest Redmine CLI release..."
        if ! effective_url=$(curl -fsSLI --retry 3 -o /dev/null -w '%{url_effective}' \
            "https://github.com/aarondpn/redmine-cli/releases/latest"); then
            fatal "Unable to resolve the latest Redmine CLI release"
        fi
        version=${effective_url##*/}
        version=${version#v}
        if [ -z "$version" ] || [ "$version" = "latest" ]; then
            fatal "Unable to determine the latest Redmine CLI release version"
        fi
    else
        version=${version#v}
    fi

    case "$version" in
        ''|*[!0-9A-Za-z.+-]*|[!0-9]*)
            fatal "Invalid Redmine CLI version: $version"
            ;;
    esac

    archive_name="redmine-cli-linux-${architecture}.tar.gz"
    checksum_name="redmine-cli_${version}_checksums.txt"
    release_url="https://github.com/aarondpn/redmine-cli/releases/download/v${version}"

    script_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
    if [ ! -f "$script_dir/oncreate.sh" ]; then
        fatal "Required lifecycle script is missing: $script_dir/oncreate.sh"
    fi

    work_dir="${PWD}/.redmine-cli-install.$$"
    if ! (umask 077 && mkdir "$work_dir"); then
        fatal "Unable to create installer work directory: $work_dir"
    fi
    trap 'rm -rf "$work_dir"' 0
    trap 'exit 1' HUP INT TERM

    echo "Downloading Redmine CLI ${version} for linux/${architecture}..."
    if ! curl -fsSL --retry 3 "${release_url}/${checksum_name}" -o "$work_dir/checksums.txt"; then
        fatal "Failed to download upstream checksum asset ${checksum_name}; this release may not publish checksums"
    fi
    if ! curl -fsSL --retry 3 "${release_url}/${archive_name}" -o "$work_dir/redmine-cli.tar.gz"; then
        fatal "Failed to download Redmine CLI archive ${archive_name} for version ${version}"
    fi

    if ! checksum=$(awk -v filename="$archive_name" '
        $2 == filename {
            count++
            value = $1
        }
        END {
            if (count != 1) exit 1
            print value
        }
    ' "$work_dir/checksums.txt"); then
        fatal "Upstream checksum asset does not contain exactly one entry for ${archive_name}"
    fi

    case "$checksum" in
        ''|*[!0-9a-fA-F]*)
            fatal "Invalid SHA-256 checksum for ${archive_name}"
            ;;
    esac
    if [ "${#checksum}" -ne 64 ]; then
        fatal "Invalid SHA-256 checksum length for ${archive_name}"
    fi
    if ! printf '%s  %s\n' "$checksum" "$work_dir/redmine-cli.tar.gz" | sha256sum -c -; then
        fatal "SHA-256 verification failed for ${archive_name}"
    fi

    if ! tar -xzf "$work_dir/redmine-cli.tar.gz" -C "$work_dir" redmine; then
        fatal "Failed to extract redmine binary from ${archive_name}"
    fi
    if [ ! -f "$work_dir/redmine" ]; then
        fatal "Redmine CLI archive does not contain the expected redmine binary"
    fi
    install -m 0755 "$work_dir/redmine" /usr/local/bin/redmine
}

echo "Activating feature 'redmine-cli'"
echo "User: ${_REMOTE_USER}     User home: ${_REMOTE_USER_HOME}"

install_redmine_cli
echo "Redmine CLI installed"

mkdir -p "$LIFECYCLE_SCRIPTS_DIR"
cp "$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/oncreate.sh" \
    "${LIFECYCLE_SCRIPTS_DIR}/oncreate.sh"
chmod 0755 "${LIFECYCLE_SCRIPTS_DIR}/oncreate.sh"

echo "Finished installing $FEATURE_ID"
