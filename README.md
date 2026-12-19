# @webship.co/workspace-actual-budget

<p align="center"><img src="https://raw.githubusercontent.com/webship/actual-budget-steps/2.0.x/assets/logo.svg" alt="Actual Budget logo" width="96"></p>

<!-- links:start -->
**Links:** [npm](https://www.npmjs.com/package/@webship.co/workspace-actual-budget) · [GitHub](https://github.com/webship/workspace-actual-budget) · [Issues](https://github.com/webship/workspace-actual-budget/issues) · [Releases](https://github.com/webship/workspace-actual-budget/releases) · [Webship Workspace](https://webship.co/docs/webship-workspace/1.0.x)
<!-- links:end -->

The budgeting app for the [Webship Workspace](https://github.com/webship/workspace) dashboard.
[Actual Budget](https://actualbudget.org) is an open-source personal finance app (envelope budgeting, local-first)
with its own sync server. This plugin brings it into the workspace:

- a builder for a **budget server** project: the sync server from npm (it serves the web app), its password and a
  made-up sample budget;
- a tool that says where a server is, lists its budget files, runs another release, makes the sample budget, and sets
  or holds the password;
- the [budgeting step pack](https://github.com/webship/actual-budget-steps) wired into the server's testing setup, with
  its account and a first feature;
- its AI items (two agents, a skill, a command and two prompts), each listed in the workspace folder of its kind.

The workspace is container-based (DDEV by default): a server is a row like any other, so the row menus the core draws
(start, stop, launch, clone, remove, tests) work on it unchanged. The plugin claims its servers with a file of its own
(`.ddev/config.actual-budget.yaml`), so the Tests menu of the row offers the plugin's test users (see
[The server's account](#the-servers-account)).

It is made from the reference platform plugin, `@webship.co/workspace-wordpress`, and runs its server the way the
workspace's Node.js plugins do: a generic project whose web container runs the app as a daemon.

## Install

```bash
cd ~/workspace
bash core/scripts/plugins.sh --require @webship.co/workspace-actual-budget --with-needs   # npm install into the dashboard
bash core/scripts/plugins.sh --activate actual-budget --with-needs                        # plugins.actual-budget in settings.yml
bash core/scripts/plugins.sh --install actual-budget                                      # commands, functions, args, AI items
bash core/scripts/plugins.sh --configure actual-budget                                    # nothing to configure: it has no settings file
```

Or the same steps with the core's command line, from the workspace: `webship-workspace plugin require actual-budget --with-needs`, then `plugin activate`, `plugin install` (and `plugin configure`) with the same name.

The same four steps are buttons on the dashboard's **Settings → Plugins** page. `--install` is idempotent.
`--uninstall` removes what it placed; an AI item you edited stays. `--remove actual-budget` then takes the package out
of the dashboard.

Everything the plugin carries lands in the folder it belongs to, when that folder is an active workspace folder:

| What | Lands in |
| --- | --- |
| `cmd-actual-budget-project.sh`, `cmd-tools-actual-budget.sh` | every active sites folder: `dev/`, `test/`, `sandboxes/`, `demos/` |
| The agents `actual-budget-site-builder`, `actual-budget-tester` | `ai-agents/` |
| The skill `actual-budget-scenarios` | `ai-skills/` |
| The command `/actual-budget-test` | `ai-commands/` |
| The prompts `actual-budget-build-and-test`, `actual-budget-month-recipes` | `ai-prompts/` |

There they are listed like any other item of the folder, and installed into Claude Code from there.

## What it needs

A workspace starts empty, so the manifest says what else this plugin needs (`needs`):

- one sites folder, for the builder and the tool: `dev`, `test`, `sandboxes`, `demos` (`dev` is the one added when none is there). The folder also carries `cmd-tools-testing.sh` and the Users tools this plugin's hooks answer to.
- `ai-agents`, `ai-skills`, `ai-commands` and `ai-prompts`: the AI folders its agents, its skill, its command and its prompts are placed in.

`--require` says so, `--activate` and `--install` stop until the workspace has them, and `--with-needs` adds what is missing first:

```bash
bash core/scripts/plugins.sh --activate actual-budget --with-needs   # dev and the four AI folders are required, activated and installed first
bash core/scripts/plugins.sh --install actual-budget
```

Everything runs in containers, through the container tool the workspace already needs: the server is Node.js in the
project's web container, npm fetches the test site from the step pack's package and installs the sync server there,
and the tool asks the server with curl and node in the same container. The plugin asks for no command of its own on
the machine. Its projects run on DDEV, the workspace's default runtime; the builder and the tool do not serve the other
runtimes of the workspace yet.

A server is light: one web container capped at 1 GB, no database, about 250 MB of memory in use, on the image the
workspace's generic projects share, and about 300 MB of the sync server and its web app in the project.

**The plugin's name has a dash.** The core's tools look for its functions with the dash turned into an underscore
(`set_actual_budget_users`), and the cancel with the dash kept (`cancel_actual-budget_users`, webship/workspace#1154):
the plugin defines both names.

## What the package holds

| Path | What it is |
| --- | --- |
| `commands/cmd-actual-budget-project.sh` | The builder, in the Build list as **Budget server (a personal finance app, with its password and a sample budget)**, installed into every sites folder |
| `commands/cmd-tools-actual-budget.sh` | A server of the folder: where it is, its budget files, the release of its server and another release, the sample budget, its password |
| `scripts/functions/fun-actual-budget.sh` | The bash functions behind both, sourced by bootstrap once installed; the names the core's tools look for (`set_actual_budget_users`, `add_actual_budget_users`, `cancel_actual_budget_users`, `testing_configure_actual_budget`, and the same with the dash) |
| `scripts/args/arg-actual-budget.sh`, `arg-actual-budget-tool.sh` | Their argparse; the Build form draws the builder's flags from the first |
| `testing/site.feature` | The first feature a server gets when testing is set up (`tests/features/budget-server.feature`) |
| `ai/agents/actual-budget-site-builder.md` | The agent that builds and checks budget servers with these commands |
| `ai/agents/actual-budget-tester.md` | The agent that writes and runs budgeting scenarios with the step pack |
| `ai/skills/actual-budget-scenarios/` | The skill: the step pack's phrases by area, the traps found in the real app, three example features |
| `ai/commands/actual-budget-test.md` | The slash command `/actual-budget-test <site>`: set up, match every step, run, report |
| `ai/prompts/actual-budget-build-and-test.md`, `actual-budget-month-recipes.md` | Two prompts: whole launch commands for a new session |
| `src/index.ts` | `register(api)`: what the assistant is told about the budgeting app here |
| `features/actual-budget.feature` | Scenarios for the dashboard's own browser suite |

The test site itself (`site/server.js`, `site/seed.js` and `site/package.json` of `@webship-js/actual-budget-steps`) is
not copied here: the builder takes it from the step pack's package at the release line it pins (`^2.0.0`), so the
server the workspace builds is the one the pack's CI proves. `ACTUAL_BUDGET_STEPS_SOURCE=<a package tarball or a
checkout of the pack>` takes it from there instead.

The `workspacePlugin` block in `package.json` is the manifest the installer reads.

## What is different from the reference

| | WordPress (the reference) | The budget server |
| --- | --- | --- |
| Project | `--project-type=wordpress` | `--project-type=generic --webserver-type=generic`, no database, Node.js 24: the app is the web server |
| Recognised by | The DDEV project type | The file `.ddev/config.actual-budget.yaml`: the app as a daemon of the web container, its port, its data folder, and the plugin's claim on the project |
| Getting the code | `wp core download` | The test site of the step pack (`npm pack @webship-js/actual-budget-steps`), unpacked in the web container; the sync server from npm (`@actual-app/sync-server`) |
| Accounts | WP-CLI | One server password, set through the server's own first-run setup and password change (the step pack's `site/seed.js`) |
| Testing hook | Only its own sites | The same: only its own servers |
| Removing it | `ddev delete` | The same |
| Tests menu of the row | Reads the project type | The plugin's claim: the core offers the plugin's test users (`actual-budget`) |

No public domain, no account anywhere and no bank sync. Actual Budget is under the MIT licence.

## The commands

Run them from a sites folder. `--help` is safe on both.

### Build a budget server

```bash
cd ~/workspace/dev
bash cmd-actual-budget-project.sh actualbudgetsite --install --add-users --sample-budget   # the server, its password, the sample budget
bash cmd-actual-budget-project.sh actualbudgetsite --install --add-users --release 26.12.0
bash cmd-actual-budget-project.sh actualbudgetbare                                         # the project only
```

| Flag | What it does |
| --- | --- |
| `--install` | The sync server (from npm), behind the step pack's front. Without it the project only |
| `--add-users` | With `--install`: the server password, the workspace's (the account `administrator`). Without it the first visit shows the server's first-run setup |
| `--sample-budget` | With `--add-users`: the made-up sample budget "Household Sample" |
| `--release` | With `--install`: run this release of the sync server (`26.12.0`, or `latest`) |
| `--launch` | Open the app when it is ready |

The app answers at `https://actualbudgetsite.ddev.site`. A project of the same name is deleted first. A build takes
two to three minutes (the first start installs the server from npm).

The sample budget is made up from start to end, dated around the day it is made:

| | |
| --- | --- |
| Accounts | Everyday Checking, Rainy Day Savings, Travel Card (on budget); Home Investment (off budget); Old Wallet (closed) |
| Categories | Everyday: Groceries, Dining Out, Transport; Home: Rent, Utilities; Fun: Hobbies |
| Transactions | this month and the two before it: pay, rent, groceries, power, travel, dining, a hobby |
| Budget | each of those months, with the overspending of Dining Out rolled over |
| Rule, schedule | City Transit is always "Transport"; the rent every month |

### Check a server

```bash
bash cmd-tools-actual-budget.sh mysite                    # where the app is, its release, its password
bash cmd-tools-actual-budget.sh mysite --files            # the budget files of the server
bash cmd-tools-actual-budget.sh mysite --info             # the release of the sync server
bash cmd-tools-actual-budget.sh mysite --release latest   # run another release (a release number, or latest)
bash cmd-tools-actual-budget.sh mysite --sample-budget    # the sample budget, if it is not there
```

`mysite` is a budget server of the folder. The requests go from its web container to the app
(`http://127.0.0.1:5006` there): no port of the host, no certificate.

### The server's account

The server has one password (several users need an OpenID provider, which this plugin does not set up):

| Account | What it is |
| --- | --- |
| `administrator` | the server password, the workspace's shared one |

**Cancel** holds the server: its password becomes a long random one kept in the project (`site/data/.held-password`,
only its owner reads it), and the server refuses the workspace's password. **Add** gives it back. The password reaches
the container in a file only its owner reads, removed right after: never on a command line.

```bash
bash cmd-tools-actual-budget.sh actualbudgetsite --add-users        # the workspace's password again
bash cmd-tools-actual-budget.sh actualbudgetsite --cancel-users     # hold the server
bash cmd-tools-add-users.sh actualbudgetsite actual-budget          # the core's tools, with the plugin's list (the row's Tests menu)
bash cmd-tools-cancel-users.sh actualbudgetsite actual-budget
```

The server refuses every sign-in from an address for 15 minutes after five wrong passwords.

### Test the budget server

```bash
bash cmd-tools-testing.sh actualbudgetsite                 # webship-js, the budgeting step pack, the account, a first feature
bash cmd-tools-testing.sh actualbudgetsite --run           # run the suite in the container
bash cmd-tools-testing.sh actualbudgetsite --run --path tests/features/budget-server.feature
```

`cmd-tools-testing.sh` is the workspace's own. For a server of this plugin it also adds
`@webship-js/actual-budget-steps` to `package.json`, lists its step definitions in `cucumber.js` after webship-js's own,
and writes the wait (`budgetApp: { wait: 30 }`), the account in the users registry, the tags that keep the pack's
assertions that must fail out of a normal run, its address in place of the starter's `http://localhost:8080`, and
`tests/features/budget-server.feature`. Run it again and it adds what is missing and keeps what you changed. A
project the plugin did not build is left alone.

A scenario of your own reads like this one (the skill `actual-budget-scenarios` lists the phrases by area):

```gherkin
Feature: A month of the budget
  Scenario: Money assigned to a category is what is left to spend
    Given I sign in to the budget server as "administrator"
    And I start a new budget file "Budget Practice"
    And I add the account "Everyday Checking" with a balance of "1,000.00"
    When I switch to the "Budget" page
    And I budget "300.00" for the category "Food"
    Then the category "Food" should have "300.00" as balance
    And the amount to budget should be "700.00"
```

`tests/features/budget-server.feature` and the features of the step pack pass on a server built with `--install
--add-users --sample-budget`.

## The AI items

`ai/` in the package holds one folder per kind, the manifest's `ai` block names each item, and `--install` places
it in the workspace folder of that kind.

| Kind | Item | Use it to |
| --- | --- | --- |
| Agent | `actual-budget-site-builder` | Build and check a budget server, switch its release, set or hold its password, in containers only |
| Agent | `actual-budget-tester` | Set the testing stack up, look at the app in the Playwright MCP browser first, write scenarios from the pack's steps and run them; it never changes the password in a suite and never writes a platform name into a step phrase |
| Skill | `actual-budget-scenarios` | Write a scenario from phrases that exist: the pack's steps by area, the traps found in the real app, and three features that pass on a server |
| Command | `/actual-budget-test <site> [feature or @tag]` | Run the suite of a site from inside a session: set up when missing, match every step, run, report what failed and why |
| Prompt | `actual-budget-build-and-test` | Start a session that builds a server, says what it is, sets the testing stack up and runs the first feature |
| Prompt | `actual-budget-month-recipes` | Start a session that writes and runs the scenarios of a part of the app, from what it really shows |

After `--install` each is in its folder on the dashboard. **Install** there puts an agent, a skill or a command
into Claude Code (`~/.claude/agents`, `~/.claude/skills`, `~/.claude/commands`), or from the command line:

```bash
cd ~/workspace/ai-agents   && bash cmd-tools-ai-items.sh actual-budget-tester --install
cd ~/workspace/ai-skills   && bash cmd-tools-ai-items.sh actual-budget-scenarios --install
cd ~/workspace/ai-commands && bash cmd-tools-ai-items.sh actual-budget-test --install
```

A prompt is not installed: it is the whole `claude …` launch command of a new session, and the dashboard's
**New screen** form lists it as a template. By hand, fill the placeholders in and run the command of the file from
the folder it names.

The items are written for any AI CLI, with Claude Code as the default shape: the frontmatter and the file layout
are Claude Code's, the body of each item is plain Markdown that names no tool or feature of one CLI, a command says
in words what its arguments are, and the text between the triple quotes of a prompt can be given to another AI CLI
as it is.

Every step phrase the items show is checked against the definitions of the step pack and of webship-js
(`tests/fixtures/step-definitions.txt`), and every command and flag against the plugin's own.

## Develop it

```bash
npm install     # builds dist/ (TypeScript)
npm run lint
npm test        # the manifest, the commands, the AI items, the functions against a scaffolded project
```

CI runs the same on Node.js 24 and 26, parses every shell script, and runs the plugin's `features/actual-budget.feature`
against a dashboard with this plugin installed (`webship/workspace/.github/workflows/plugin-browser-suite.yml`).

## Languages

The strings this plugin draws are in `i18n/en.json`, written from the sources by the core's extractor, and translated in `i18n/ar.json`, which the manifest's `translations` ships. On a dashboard drawn in Arabic the plugin's menus, pages and settings labels are in Arabic; an older dashboard shows the English text.

After changing a text a person reads, run `WORKSPACE_APP=<core>/core/workspace-app npm run i18n` and add its translation to each catalog: `npm test` fails on a string that is not in the catalogs.

## Sponsor

Webship-js, its step packs, Webship Workspace and its plugins are free and open source. If they help your team, please [sponsor Webship](https://webship.co/sponsor). Sponsorship keeps them working with every new release of the platforms they test.

## Logo

The logo is the Actual Budget mark from [Simple Icons](https://simpleicons.org) 16.37.0 (CC0-1.0), filled with its brand
colour, shown from the step pack's repository. The Actual Budget name and logo belong to their owner; this plugin is
not affiliated with or endorsed by them.
