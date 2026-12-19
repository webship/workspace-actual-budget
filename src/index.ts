/**
 * The budgeting app for Webship Workspace: a plugin for Actual Budget, the open-source personal finance app with its
 * own sync server.
 *
 * What the package carries is placed by the installer from the manifest: the budget server builder and its check tool
 * in the sites folders, their functions and argparse under core/scripts/plugins/actual-budget/ (with the first feature
 * of a server), and its AI items (ai/ in this package) in the folder of their kind: the agents in AI Agents, the skill
 * in AI Skills, the command in AI Commands, the prompts in AI Prompts. Its testing hook adds the budgeting step pack,
 * the server's account and a first feature to the testing setup of a server it built. The dashboard needs nothing
 * drawn for it: the builder is in the Build list because it is a cmd-*-project.sh, the row menus are the core's, the
 * AI items are listed like any other. What register() adds is what the assistant is told.
 *
 * Everything the dashboard is asked for goes through `api`; this package requires nothing from the dashboard's own
 * files, so it can be installed from npm and removed without a trace.
 */

import type { PluginApi } from '@webship.co/workspace-plugin-api';

/**
 * The plugin's name. A budget server is a generic DDEV project: the plugin claims it with
 * .ddev/config.actual-budget.yaml, and the core's tools call its functions under actual-budget (actual_budget with
 * underscores).
 */
export const PLATFORM = 'actual-budget';

/** The commands the installer places in every sites folder. */
export const COMMANDS = ['cmd-actual-budget-project.sh', 'cmd-tools-actual-budget.sh'];

/** The agents the installer places in the AI Agents folder. */
export const AGENTS = ['actual-budget-site-builder', 'actual-budget-tester'];

/** The skill the installer places in the AI Skills folder (a folder each, with its SKILL.md). */
export const SKILLS = ['actual-budget-scenarios'];

/** The slash command the installer places in the AI Commands folder. */
export const AI_COMMANDS = ['actual-budget-test'];

/** The prompts the installer places in the AI Prompts folder: each a whole launch command for a new session. */
export const PROMPTS = ['actual-budget-build-and-test', 'actual-budget-month-recipes'];

/** What the assistant is told about the budgeting app in this workspace. */
export function assistantContext(): string {
  return [
    'The budgeting app (a plugin, @webship.co/workspace-actual-budget): Actual Budget, the open-source personal finance app with its own sync server.',
    'A budget server is built with `bash cmd-actual-budget-project.sh <name> --install --add-users --sample-budget` from a sites folder (dev, test, sandboxes, demos):',
    'a generic project with no database (1 GB) that runs the sync server from npm (it serves the web app) behind a small front of the step pack, at https://<name>.ddev.site;',
    '`--add-users` sets the server password (the workspace\'s; the server has one password, the account administrator), `--sample-budget` makes the made-up sample budget "Household Sample", `--release <release>` runs another release.',
    '`bash cmd-tools-actual-budget.sh <name>` says where the app is; `--files` lists the budget files, `--info` the release, `--release <release>` switches it, `--sample-budget` makes the sample, `--add-users` / `--cancel-users` the password.',
    '`bash cmd-tools-testing.sh <name>` adds the budgeting step pack @webship-js/actual-budget-steps, the account and a first feature to the server\'s tests; `--run` runs the suite.',
    `For budgeting work, hand over to the agents ${AGENTS.map((a) => `\`${a}\``).join(' and ')}.`,
    `The plugin also places the skill ${SKILLS.map((a) => `\`${a}\``).join(', ')} (the step pack's phrases, by area) in ai-skills/,`,
    `the command ${AI_COMMANDS.map((a) => `\`/${a} <site>\``).join(', ')} in ai-commands/ and the prompts ${PROMPTS.map((a) => `\`${a}\``).join(' and ')} in ai-prompts/.`,
    'Made-up accounts, payees and amounts only: never real bank data, and no bank sync.',
  ].join(' ');
}

export function register(api: PluginApi): void {
  api.addAssistantContext(assistantContext);
}
