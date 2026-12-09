#!/usr/bin/env bash

set -e

# shellcheck source=/dev/null
source dev-container-features-test-lib

offline_switch() (
    set -euo pipefail
    local link="$HOME/.redmine-cli.yaml"
    local target="/dc/redmine-cli/.redmine-cli.yaml"
    local backup="${target}.test-backup.$$"
    local had_target=0

    test -L "$link" && test "$(readlink "$link")" = "$target" || exit 1
    test ! -e "$backup" && test ! -L "$backup" || exit 1
    if test -e "$target" || test -L "$target"; then
        test -f "$target" && test ! -L "$target" || exit 1
        mv "$target" "$backup" || exit 1
        had_target=1
    fi
    restore() {
        rm -f "$target" || return 1
        if [ "$had_target" = 1 ]; then
            mv "$backup" "$target" || return 1
        fi
        if ! test -L "$link" || test "$(readlink "$link")" != "$target"; then
            rm -f "$link" || return 1
            ln -s "$target" "$link" || return 1
        fi
    }
    trap restore EXIT
    trap 'exit 1' HUP INT TERM
    umask 077
    cat > "$target" <<'EOF' || exit 1
active_profile: first
profiles:
  first:
    server: https://first.example.invalid
  second:
    server: https://second.example.invalid
EOF
    env -i HOME="$HOME" PATH="$PATH" REDMINE_NO_UPDATE_CHECK=1 \
        redmine auth switch second || exit 1
    test -L "$link" && test "$(readlink "$link")" = "$target" || exit 1
    grep -Eq '^active_profile: "?second"?$' "$target" || exit 1
    env -i HOME="$HOME" PATH="$PATH" REDMINE_NO_UPDATE_CHECK=1 \
        redmine auth list | grep -E '^\* second: +https://second\.example\.invalid$' || exit 1
)

check "Redmine CLI installed" bash -c 'command -v redmine'
check "Redmine CLI runs" redmine --version
check "Lifecycle script installed" test -x /usr/local/share/devcontainer-features/redmine-cli/scripts/oncreate.sh
check "Persistent directory writable" test -w /dc/redmine-cli
check "Home config links to persistent config" bash -c 'test -L "$HOME/.redmine-cli.yaml" && test "$(readlink "$HOME/.redmine-cli.yaml")" = /dc/redmine-cli/.redmine-cli.yaml'
check "Offline CLI switch preserves link and updates persistent config" offline_switch
