#!/usr/bin/env bash

set -e

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "Goss legacy asset pinned version" bash -c "goss --version | grep -F 'v0.4.9'"

reportResults
