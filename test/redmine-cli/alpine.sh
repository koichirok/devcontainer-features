#!/usr/bin/env bash
set -e
# shellcheck source-path=SCRIPTDIR
source _default.sh
check "Alpine image" bash -c '. /etc/os-release && test "$ID" = alpine'
reportResults
