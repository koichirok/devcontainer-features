#!/usr/bin/env bash

set -e

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "Goss installed on Fedora" bash -c "goss --version"
check "Fedora image" bash -c '. /etc/os-release && test "$ID" = fedora'

reportResults
