#!/usr/bin/env bash

set -e

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "Goss installed on Alpine" bash -c "goss --version"
check "Alpine image" bash -c '. /etc/os-release && test "$ID" = alpine'

reportResults
