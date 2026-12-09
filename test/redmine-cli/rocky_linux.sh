#!/usr/bin/env bash
set -e
# shellcheck source-path=SCRIPTDIR
source _default.sh
check "Rocky Linux image" bash -c '. /etc/os-release && test "$ID" = rocky'
reportResults
