#!/usr/bin/env bash
set -e
# shellcheck source-path=SCRIPTDIR
source _default.sh
check "Debian image" bash -c '. /etc/os-release && test "$ID" = debian'
reportResults
