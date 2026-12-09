#!/bin/sh
set -e

fatal() {
    echo "$1" >&2
    exit 1
}

ensure_curl() {
    if command -v curl >/dev/null 2>&1; then
        return
    fi

    echo "curl is not installed; installing required packages..."
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update
        apt-get install -y --no-install-recommends curl ca-certificates
        rm -rf /var/lib/apt/lists/*
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache curl ca-certificates
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y curl ca-certificates
    elif command -v yum >/dev/null 2>&1; then
        yum install -y curl ca-certificates
    else
        fatal "Cannot install required packages curl and ca-certificates: no supported package manager found"
    fi
}

ensure_bash() {
    if command -v bash >/dev/null 2>&1; then
        return
    fi

    echo "bash is not installed; installing required package..."
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update
        apt-get install -y --no-install-recommends bash
        rm -rf /var/lib/apt/lists/*
    elif command -v apk >/dev/null 2>&1; then
        apk add --no-cache bash
    elif command -v dnf >/dev/null 2>&1; then
        dnf install -y bash
    elif command -v yum >/dev/null 2>&1; then
        yum install -y bash
    else
        fatal "Cannot install required package bash: no supported package manager found"
    fi
}

normalize_number() {
    number=$1
    while [ "${number#0}" != "$number" ]; do
        number=${number#0}
    done
    [ -n "$number" ] || number=0
    printf '%s' "$number"
}

echo "Activating feature 'goss'"

# Feature option IDs are exposed as uppercase environment variables without added underscores.
install_dgoss=${INSTALLDGOSS:-true}
install_dcgoss=${INSTALLDCGOSS:-false}
case "$install_dgoss" in
    true|false) ;;
    *) fatal "Invalid installDgoss value: $install_dgoss (expected true or false)" ;;
esac
case "$install_dcgoss" in
    true|false) ;;
    *) fatal "Invalid installDcgoss value: $install_dcgoss (expected true or false)" ;;
esac

system=$(uname -s)
machine=$(uname -m)
if [ "$system" != "Linux" ]; then
    fatal "Unsupported operating system: $system (Goss feature requires Linux)"
fi

case "$machine" in
    x86_64|amd64)
        modern_arch=x86_64
        legacy_arch=amd64
        ;;
    aarch64|arm64)
        modern_arch=arm64
        legacy_arch=arm64
        ;;
    arm|aarch32|armv6|armv6l|armv7|armv7l)
        modern_arch=armv6
        legacy_arch=arm
        ;;
    i?86)
        modern_arch=i386
        legacy_arch=386
        ;;
    ppc64le)
        modern_arch=ppc64le
        legacy_arch=
        ;;
    s390x)
        modern_arch=s390x
        legacy_arch=s390x
        ;;
    *)
        fatal "Unsupported architecture: $machine"
        ;;
esac

ensure_curl
if [ "$install_dgoss" = true ] || [ "$install_dcgoss" = true ]; then
    ensure_bash
fi

version=${VERSION:-latest}
if [ "$version" = "latest" ]; then
    echo "Resolving latest Goss release..."
    if ! effective_url=$(curl -fsSLI --retry 3 -o /dev/null -w '%{url_effective}' \
        "https://github.com/goss-org/goss/releases/latest"); then
        fatal "Failed to resolve the latest Goss release"
    fi
    tag=${effective_url##*/}
    if [ -z "$tag" ] || [ "$tag" = latest ]; then
        fatal "Unable to determine the latest Goss release tag"
    fi
    version=${tag#v}
else
    version=${version#v}
    tag="v${version}"
fi

case "$version" in
    ''|*[!0-9.]*|*.*.*.*)
        fatal "Invalid Goss version: $version"
        ;;
    *.*.*)
        ;;
    *)
        fatal "Invalid Goss version: $version"
        ;;
esac

major=${version%%.*}
version_rest=${version#*.}
minor=${version_rest%%.*}
patch=${version_rest#*.}
for component in "$major" "$minor" "$patch"; do
    case "$component" in
        ''|*[!0-9]*)
            fatal "Invalid Goss version: $version"
            ;;
    esac
    if [ "${#component}" -gt 9 ]; then
        fatal "Invalid Goss version: $version"
    fi
done

major_num=$(normalize_number "$major")
minor_num=$(normalize_number "$minor")
patch_num=$(normalize_number "$patch")
legacy_release=false
if [ "$major_num" -eq 0 ] &&
    { [ "$minor_num" -lt 4 ] || { [ "$minor_num" -eq 4 ] && [ "$patch_num" -le 9 ]; }; }; then
    legacy_release=true
fi

if [ "$legacy_release" = true ] && [ -z "$legacy_arch" ]; then
    fatal "Goss $tag does not provide a release for architecture $machine"
fi

# Releases through v0.4.9 use flat binary assets; v0.4.10 onward use tarballs.
temp_dir=$(mktemp -d) || fatal "Failed to create a temporary directory"
trap 'rm -rf "$temp_dir"' EXIT

if [ "$legacy_release" = true ]; then
    goss_asset="goss-linux-${legacy_arch}"
    goss_url="https://github.com/goss-org/goss/releases/download/${tag}/${goss_asset}"
    echo "Downloading Goss ${tag} for linux/${legacy_arch}..."
    if ! curl -fsSL --retry 3 "$goss_url" -o "$temp_dir/goss"; then
        fatal "Failed to download Goss asset $goss_asset for release $tag"
    fi
else
    goss_asset="goss_${version}_linux_${modern_arch}.tar.gz"
    goss_url="https://github.com/goss-org/goss/releases/download/${tag}/${goss_asset}"
    echo "Downloading Goss ${tag} for linux/${modern_arch}..."
    if ! curl -fsSL --retry 3 "$goss_url" -o "$temp_dir/goss.tar.gz"; then
        fatal "Failed to download Goss asset $goss_asset for release $tag"
    fi
    if ! tar -xzf "$temp_dir/goss.tar.gz" -C "$temp_dir" goss; then
        fatal "Failed to extract Goss executable from $goss_asset"
    fi
fi

mkdir -p /usr/local/bin || fatal "Failed to create /usr/local/bin"
if ! install -m 0755 "$temp_dir/goss" /usr/local/bin/goss; then
    fatal "Failed to install Goss to /usr/local/bin/goss"
fi

for tool in dgoss dcgoss; do
    if [ "$tool" = dgoss ] && [ "$install_dgoss" != true ]; then
        continue
    fi
    if [ "$tool" = dcgoss ] && [ "$install_dcgoss" != true ]; then
        continue
    fi
    tool_url="https://raw.githubusercontent.com/goss-org/goss/${tag}/extras/${tool}/${tool}"
    echo "Downloading ${tool} from Goss source ${tag}..."
    if ! curl -fsSL --retry 3 "$tool_url" -o "$temp_dir/$tool"; then
        fatal "Failed to download $tool from Goss source for release $tag; the selected release may not provide it"
    fi
    if ! install -m 0755 "$temp_dir/$tool" "/usr/local/bin/$tool"; then
        fatal "Failed to install $tool to /usr/local/bin/$tool"
    fi
done

echo "Goss ${tag} installed"
