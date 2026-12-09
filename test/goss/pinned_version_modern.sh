#!/usr/bin/env bash

set -e

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "Goss tarball asset pinned version" bash -c "goss --version | grep -F '0.4.10'"

reportResults
