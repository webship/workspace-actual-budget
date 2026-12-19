#!/usr/bin/env bash

# workspace-name: Budget server (a personal finance app, with its password and a sample budget)

# Installed by the budgeting plugin (plugins.sh --install actual-budget); __WORKSPACE__ is the workspace it was
# installed into.
#
# Build a budget server project in containers: a generic project at https://<name>.ddev.site. With --install the
# budgeting app's sync server (from npm; it serves the web app); with --add-users its password (the workspace's, for
# the account administrator); with --sample-budget the made-up sample budget "Household Sample" too; --release
# <release> runs another release of the server.

# Bootstrap.
# Find the workspace tooling from this script, so a fresh clone needs no setup.
WORKSPACE_SCRIPTS="${WORKSPACE_SCRIPTS:-$(cd "$(dirname "${BASH_SOURCE[0]}")/../core/scripts" && pwd)}";
source ${WORKSPACE_SCRIPTS}/bootstrap.sh || exit 1 ;

# Load workspace settings.
eval $(parse_yaml ${WORKSPACE_CONFIG}/workspace.__WORKSPACE__.settings.yml);

# Distribution.
distribution_name="actual-budget";
distribution_title="Budget server";
distribution_webroot="";

ARGPARSE_DESCRIPTION="Build a budget server project in __WORKSPACE__"
# The args file comes with the plugin: core/scripts/plugins/actual-budget/ is where plugins.sh --install puts it.
source ${WORKSPACE_SCRIPTS}/plugins/actual-budget/args/arg-actual-budget.sh || exit 1 ;

shift $#;

actual_budget_build ;
