#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='A budget server project of this folder (built by cmd-actual-budget-project.sh).')
parser.add_argument('-f', '--files',
                    action='store_true',
                    default=False,
                    help='List the budget files the server holds.')
parser.add_argument('--info',
                    action='store_true',
                    default=False,
                    help='Say which release of the sync server the project runs.')
parser.add_argument('-r', '--release',
                    default="",
                    help='Run another release of the sync server (from npm), then start the app again. Example: --release 26.12.0, or --release latest')
parser.add_argument('-s', '--sample-budget',
                    action='store_true',
                    default=False,
                    help='Make the sample budget "Household Sample" on the server, if it is not there yet (made up from start to end).')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='Set the server password again: the workspace\'s, for the account administrator.')
parser.add_argument('-x', '--cancel-users',
                    action='store_true',
                    default=False,
                    help='Hold the server: its password becomes a long random one kept in the project, so it refuses the workspace\'s until --add-users.')
ARGEOF
