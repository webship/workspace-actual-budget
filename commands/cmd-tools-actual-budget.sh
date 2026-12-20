#!/usr/bin/env bash

# Installed by the budgeting plugin (plugins.sh --install actual-budget); __WORKSPACE__ is the workspace it was
# installed into.
#
# A budget server project of this folder: where the app is and what it runs, the budget files it holds, the release
# of its server (and another release), the sample budget, its password. Nothing here runs on the host: the requests
# go from the project's web container.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="actual-budget";

ARGPARSE_DESCRIPTION="Check a budget server of __WORKSPACE__: where the app is, its budget files, the release of its server (or another one), the sample budget, its password"
# The args file comes with the plugin: core/scripts/plugins/actual-budget/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/actual-budget/args/arg-actual-budget-tool.sh || exit 1 ;

shift $#;

actual_budget_tool ;
