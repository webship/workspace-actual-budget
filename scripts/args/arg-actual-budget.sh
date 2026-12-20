#!/usr/bin/env bash

argparse "$@" <<ARGEOF || exit 1
parser.add_argument('PROJECT_NAME',
                    help='The name of the project: its folder, its DDEV project and its host name.')
parser.add_argument('-i', '--install',
                    action='store_true',
                    default=False,
                    help='Install the budget server in the project: the sync server from npm, which serves the web app. Without it the project only.')
parser.add_argument('-a', '--add-users',
                    action='store_true',
                    default=False,
                    help='With --install, set the server password: the workspace\'s, for the account administrator. Without it the first visit shows the server\'s first-run setup.')
parser.add_argument('-s', '--sample-budget',
                    action='store_true',
                    default=False,
                    help='With --add-users, make the sample budget "Household Sample" on the server: accounts, categories, payees, three months of transactions, a rule and a schedule, all made up.')
parser.add_argument('-r', '--release',
                    default="",
                    help='With --install, run this release of the sync server instead of the one the test site pins. Example: --release 26.12.0, or --release latest')
parser.add_argument('-l', '--launch',
                    action='store_true',
                    default=False,
                    help='Open the app in a browser when the project is ready.')
ARGEOF
