#!/usr/bin/env bash

set -e

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "Goss is on PATH and executable" bash -c \
    'path=$(command -v goss) && test -x "$path"'
check "dgoss is absent" bash -c '! command -v dgoss >/dev/null 2>&1'
check "dcgoss is absent" bash -c '! command -v dcgoss >/dev/null 2>&1'
check "Goss runs" bash -c "goss --version"

reportResults
