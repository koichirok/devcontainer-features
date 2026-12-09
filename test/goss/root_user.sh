#!/usr/bin/env bash

set -e

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "Runs as root" bash -c 'test "$(id -u)" -eq 0'

reportResults
