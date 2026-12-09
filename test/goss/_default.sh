#!/usr/bin/env bash

set -e

# Import test library bundled with the devcontainer CLI (provides `check` and `reportResults`)
# shellcheck source=/dev/null
source dev-container-features-test-lib

for executable in goss dgoss; do
    check "$executable is on PATH and executable" bash -c \
        "path=\$(command -v $executable) && test -x \"\$path\""
done

check "dcgoss is absent" bash -c '! command -v dcgoss >/dev/null 2>&1'
check "dgoss script parses" bash -c 'bash -n "$(command -v dgoss)"'
check "Goss runs" bash -c "goss --version"

reportResults
