#!/usr/bin/env bash
# Run from the host: bash test/redmine-cli/lifecycle.sh
# Containers and the named volume are isolated from the host's HOME and /dc.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
image="${REDMINE_TEST_IMAGE:-mcr.microsoft.com/devcontainers/base:ubuntu}"
volume="redmine-cli-lifecycle-test-$(id -u)-$$"
script="$root/src/redmine-cli/oncreate.sh"

test -f "$script"
if docker volume inspect "$volume" >/dev/null 2>&1; then
    echo "Refusing to reuse existing volume: $volume" >&2
    exit 1
fi
docker volume create "$volume" >/dev/null
trap 'docker volume rm "$volume" >/dev/null' EXIT

run_case() {
    docker run --rm --network none -i \
        --mount "type=volume,source=$volume,target=/dc/redmine-cli" \
        --mount "type=bind,source=$script,target=/oncreate.sh,readonly" \
        --env HOME=/root --entrypoint bash "$image" -s -- "$1" <<'CONTAINER'
set -euo pipefail
config="$HOME/.redmine-cli.yaml"
target=/dc/redmine-cli/.redmine-cli.yaml
backup="$config.backup"
run() { bash /oncreate.sh; }
reset_volume() { rm -f "$target"; }
case "$1" in
    fresh)
        reset_volume
        run
        test -f "$target"
        test -L "$config" && test "$(readlink "$config")" = "$target"
        test "$(stat -c %a /dc/redmine-cli)" = 700
        test "$(stat -c %a "$target")" = 600
        printf 'persistent synthetic data\n' > "$target"
        run
        grep -Fx 'persistent synthetic data' "$target"
        ;;
    reused_volume)
        grep -Fx 'persistent synthetic data' "$target"
        run
        grep -Fx 'persistent synthetic data' "$config"
        test -L "$config"
        ;;
    migration)
        reset_volume
        printf 'old synthetic data\n' > "$config"
        chmod 644 "$config"
        run
        test -L "$config"
        grep -Fx 'old synthetic data' "$target"
        test "$(stat -c %a "$target")" = 600
        run
        grep -Fx 'old synthetic data' "$target"
        ;;
    conflict)
        printf 'volume synthetic data\n' > "$target"
        printf 'home synthetic data\n' > "$config"
        run
        test -L "$config"
        grep -Fx 'volume synthetic data' "$target"
        grep -Fx 'home synthetic data' "$backup"
        test "$(stat -c %a "$backup")" = 600
        run
        grep -Fx 'home synthetic data' "$backup"
        ;;
    backup_collision)
        printf 'volume synthetic data\n' > "$target"
        printf 'home synthetic data\n' > "$config"
        printf 'backup synthetic data\n' > "$backup"
        if run; then exit 1; fi
        test ! -L "$config"
        grep -Fx 'volume synthetic data' "$target"
        grep -Fx 'home synthetic data' "$config"
        grep -Fx 'backup synthetic data' "$backup"
        ;;
    dangling_backup)
        printf 'volume synthetic data\n' > "$target"
        printf 'home synthetic data\n' > "$config"
        ln -s /missing-synthetic-target "$backup"
        if run; then exit 1; fi
        test "$(readlink "$backup")" = /missing-synthetic-target
        grep -Fx 'volume synthetic data' "$target"
        grep -Fx 'home synthetic data' "$config"
        ;;
    wrong_link)
        reset_volume
        ln -s /missing-synthetic-target "$config"
        if run; then exit 1; fi
        test "$(readlink "$config")" = /missing-synthetic-target
        test ! -e "$target"
        ;;
    correct_dangling_link)
        reset_volume
        ln -s "$target" "$config"
        run
        test -L "$config" && test -f "$target"
        ;;
    bad_target)
        reset_volume
        ln -s /missing-synthetic-target "$target"
        if run; then exit 1; fi
        test "$(readlink "$target")" = /missing-synthetic-target
        test ! -e "$config" && test ! -L "$config"
        rm "$target"
        mkfifo "$target"
        if run; then exit 1; fi
        test -p "$target"
        rm "$target"
        ;;
    hardlinked_config)
        reset_volume
        printf 'home synthetic data\n' > "$config"
        ln "$config" "$HOME/other-link"
        if run; then exit 1; fi
        test ! -L "$config"
        grep -Fx 'home synthetic data' "$HOME/other-link"
        test ! -e "$target"
        ;;
    permission_failure)
        reset_volume
        mkdir -p /home/redmine-test
        chown nobody:nogroup /home/redmine-test
        chmod 700 /home/redmine-test
        chown root:root /dc/redmine-cli
        chmod 700 /dc/redmine-cli
        printf 'home synthetic data\n' > /home/redmine-test/.redmine-cli.yaml
        chown nobody:nogroup /home/redmine-test/.redmine-cli.yaml
        if su -s /bin/bash nobody -c 'HOME=/home/redmine-test bash /oncreate.sh'; then exit 1; fi
        grep -Fx 'home synthetic data' /home/redmine-test/.redmine-cli.yaml
        test ! -e "$target"
        ;;
    cli_write)
        reset_volume
        /usr/local/share/devcontainer-features/redmine-cli/scripts/oncreate.sh
        cat > "$target" <<'EOF'
active_profile: first
profiles:
  first:
    server: https://first.example.invalid
  second:
    server: https://second.example.invalid
EOF
        REDMINE_NO_UPDATE_CHECK=1 redmine auth switch second
        test -L "$config" && test "$(readlink "$config")" = "$target"
        grep -Eq '^active_profile: "?second"?$' "$target"
        ;;
    cli_recreated)
        /usr/local/share/devcontainer-features/redmine-cli/scripts/oncreate.sh
        test -L "$config" && test "$(readlink "$config")" = "$target"
        grep -Eq '^active_profile: "?second"?$' "$target"
        REDMINE_NO_UPDATE_CHECK=1 redmine auth list | grep -F 'second.example.invalid'
        REDMINE_NO_UPDATE_CHECK=1 redmine auth switch first
        test -L "$config"
        grep -Eq '^active_profile: "?first"?$' "$target"
        ;;
esac
CONTAINER
    echo "PASS: $1"
}

for case_name in fresh reused_volume migration conflict backup_collision dangling_backup wrong_link correct_dangling_link bad_target hardlinked_config permission_failure; do
    run_case "$case_name"
done

if docker run --rm --network none --entrypoint redmine "$image" --version >/dev/null 2>&1; then
    run_case cli_write
    run_case cli_recreated
else
    echo "SKIP: CLI recreation requires REDMINE_TEST_IMAGE with the feature installed"
fi
