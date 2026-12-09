#!/usr/bin/env bash

set -e

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "Goss installed on Rocky Linux" bash -c "goss --version"
check "Rocky Linux image" bash -c '. /etc/os-release && test "$ID" = rocky'

reportResults
