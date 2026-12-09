#!/usr/bin/env bash

set -e

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "Goss is on PATH and executable" bash -c \
    'path=$(command -v goss) && test -x "$path"'
check "dgoss is absent" bash -c '! command -v dgoss >/dev/null 2>&1'
check "dcgoss is on PATH and executable" bash -c \
    'path=$(command -v dcgoss) && test -x "$path"'
check "dcgoss script parses" bash -c 'bash -n "$(command -v dcgoss)"'
check "Goss runs" bash -c "goss --version"

reportResults
