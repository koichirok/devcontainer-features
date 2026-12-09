#!/usr/bin/env bash
set -e
# shellcheck source-path=SCRIPTDIR
source _default.sh
check "Redmine CLI pinned version" bash -c "redmine --version | grep -F '2.20.3'"
reportResults
