#!/usr/bin/env bash

set -e

# shellcheck source=/dev/null
source dev-container-features-test-lib

check "Goss version is pinned" bash -c "goss --version | grep -F 'v0.4.4'"

for tool in dgoss dcgoss; do
    check "$tool matches the selected source tag" bash -c \
        "curl -fsSL 'https://raw.githubusercontent.com/goss-org/goss/v0.4.4/extras/$tool/$tool' | cmp - \"\$(command -v $tool)\""
    check "$tool is executable and parses" bash -c \
        "test -x \"\$(command -v $tool)\" && bash -n \"\$(command -v $tool)\""
done

reportResults
