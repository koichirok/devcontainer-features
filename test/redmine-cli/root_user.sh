#!/usr/bin/env bash
set -e
# shellcheck source-path=SCRIPTDIR
source _default.sh
check "Remote user is root" test "$(id -u)" = 0
reportResults
