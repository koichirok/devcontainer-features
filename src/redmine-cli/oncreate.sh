#!/bin/sh

set -eu
umask 077

volume=/dc/redmine-cli
target="${volume}/.redmine-cli.yaml"

fail() {
    echo "redmine-cli onCreate: $1" >&2
    exit 1
}

case "${HOME:-}" in
    /*) [ -d "${HOME}" ] || fail "HOME must be an existing absolute directory." ;;
    *) fail "HOME must be an existing absolute directory." ;;
esac
if [ -L "${volume}" ] || [ ! -d "${volume}" ]; then
    fail "The /dc/redmine-cli volume must be an existing directory, not a symlink."
fi

config="${HOME}/.redmine-cli.yaml"
backup="${config}.backup"
owner="$(id -u):$(id -g)"

run_privileged() {
    if [ "$(id -u)" -eq 0 ]; then
        "$@" 2>/dev/null
    elif command -v sudo >/dev/null 2>&1; then
        sudo -n "$@" 2>/dev/null
    else
        return 1
    fi
}

secure_path() {
    local path="$1" mode="$2" actual_owner
    actual_owner="$(stat -c '%u:%g' -- "${path}")" || fail "Cannot inspect ownership."
    if [ "${actual_owner}" != "${owner}" ]; then
        run_privileged chown "${owner}" -- "${path}" || fail "Cannot set ownership; root or passwordless sudo is required."
    fi
    if ! chmod "${mode}" -- "${path}" 2>/dev/null; then
        run_privileged chmod "${mode}" -- "${path}" || fail "Cannot restrict permissions."
    fi
}

single_link_file() {
    local links
    links="$(stat -c '%h' -- "$1")" || fail "Cannot inspect configuration file."
    [ "${links}" = 1 ] || fail "A configuration file has multiple hard links; refusing to modify it."
}

secure_path "${volume}" 700

home_dir="$(CDPATH= cd -P -- "${HOME}" && pwd -P)" || fail "Cannot resolve HOME."
volume_dir="$(CDPATH= cd -P -- "${volume}" && pwd -P)" || fail "Cannot resolve the volume directory."
[ "${home_dir}" != "${volume_dir}" ] || fail "HOME must not be the volume directory."

if [ -L "${target}" ] || { [ -e "${target}" ] && [ ! -f "${target}" ]; }; then
    fail "The volume configuration must be a regular file, not a symlink or special file."
fi

if [ -L "${config}" ]; then
    link_target="$(readlink -- "${config}")" || fail "Cannot read the existing configuration link."
    [ "${link_target}" = "${target}" ] || fail "The existing configuration link points elsewhere; it was left unchanged."
elif [ -e "${config}" ]; then
    [ -f "${config}" ] || fail "The existing home configuration is not a regular file."
    single_link_file "${config}"
    if [ -e "${target}" ] && { [ -e "${backup}" ] || [ -L "${backup}" ]; }; then
        fail "The configuration backup already exists; both configurations were left unchanged."
    fi
fi

target_existed=false
if [ -e "${target}" ]; then
    target_existed=true
    single_link_file "${target}"
    secure_path "${target}" 600
elif [ ! -L "${config}" ] && [ -f "${config}" ]; then
    if ! (set -C; cat -- "${config}" > "${target}") 2>/dev/null; then
        fail "Could not copy the existing configuration to the volume; the original was retained. Inspect the volume before retrying."
    fi
    secure_path "${target}" 600
else
    if ! (set -C; : > "${target}") 2>/dev/null; then
        fail "Could not initialize the volume configuration."
    fi
fi

if [ -L "${config}" ]; then
    exit 0
fi

if [ -e "${config}" ]; then
    if "${target_existed}"; then
        secure_path "${config}" 600
        if ! ln -T -- "${config}" "${backup}" 2>/dev/null; then
            fail "Could not create the configuration backup; the home configuration was retained."
        fi
        echo "redmine-cli onCreate: Existing home configuration backed up; the volume configuration takes precedence." >&2
        rm -- "${config}" || fail "Could not remove the home configuration; its backup was retained."
    else
        rm -- "${config}" || fail "Could not remove the migrated home configuration; the volume copy was retained."
    fi
fi

ln -sT -- "${target}" "${config}" 2>/dev/null || fail "Could not create the home configuration link; existing data was retained."
