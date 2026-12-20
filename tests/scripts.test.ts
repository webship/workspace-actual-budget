import test from 'node:test';
import assert from 'node:assert';
import fs from 'fs';
import os from 'os';
import path from 'path';
import { spawnSync } from 'child_process';

// Compiled, these tests run from dist/tests, so the package root is one folder further up.
const PKG = fs.existsSync(path.join(__dirname, '..', 'package.json')) ? path.join(__dirname, '..') : path.join(__dirname, '..', '..');
const FUNCTIONS = path.join(PKG, 'scripts', 'functions', 'fun-actual-budget.sh');

// The cucumber.js webship-js scaffolds, as far as the testing hook reads it.
const SCAFFOLD = `module.exports = {
  default: {
    requireModule: ['tsx/cjs'],
    require: [
      'node_modules/webship-js/tests/step-definitions/**/*.js',          // Webship-js core step definitions.
      'tests/step-definitions/**/*.js',                                  // Your custom step definitions.
    ],
    paths: ['tests/features/**/*.feature'],
    worldParameters: {
      launchUrl: process.env.LAUNCH_URL || 'http://localhost:8080',
    },
  },
};
`;

/**
 * A project folder with the testing stack scaffolded, and the tooling folder the installer would have filled. A budget
 * server of this plugin has the builder's .ddev/config.actual-budget.yaml; another project is a DDEV project of its
 * platform.
 */
function project(kind: 'demo' | 'drupal' | 'other-runtime') {
  const root = fs.mkdtempSync(path.join(os.tmpdir(), 'actual-budget-plugin-'));
  const dir = path.join(root, 'dev', 'site1');
  fs.mkdirSync(path.join(dir, '.ddev'), { recursive: true });
  if (kind === 'other-runtime') fs.rmSync(path.join(dir, '.ddev'), { recursive: true });
  else fs.writeFileSync(path.join(dir, '.ddev', 'config.yaml'), `name: site1\ntype: ${kind === 'drupal' ? 'drupal11' : 'generic'}\n`);
  if (kind === 'demo') fs.writeFileSync(path.join(dir, '.ddev', 'config.actual-budget.yaml'), 'web_extra_daemons:\n  - name: budget-app\n');
  fs.writeFileSync(path.join(dir, 'cucumber.js'), SCAFFOLD);
  fs.writeFileSync(path.join(dir, 'package.json'), JSON.stringify({ name: 'site1', devDependencies: { 'webship-js': '^2.0.21' } }, null, 2));
  const scripts = path.join(root, 'core', 'scripts');
  const plugin = path.join(scripts, 'plugins', 'actual-budget');
  fs.mkdirSync(plugin, { recursive: true });
  fs.copyFileSync(path.join(PKG, 'testing/site.feature'), path.join(plugin, 'site.feature'));
  return { root, dir, scripts };
}

/** Run bash with the plugin's functions sourced and `ddev` replaced by a recorder of its command lines. */
function bash(script: string, env: Record<string, string> = {}) {
  const fake = [
    'ddev() {',
    '  echo "ddev $*" >> "${DDEV_LOG:-/dev/null}" ;',
    '  if [ ! -t 0 ] ; then cat > /dev/null ; fi ;',
    '  case "$*" in',
    '    *describe*) echo \'{"status":"running"}\' ;;',
    '    */health*) echo \'{"status":"UP"}\' ;;',
    '    *"node -p"*) echo "26.12.0" ;;',
    '    *"seed.js --counts"*) printf "file Household Sample\\nfile Trip Planning\\nsample accounts 5\\n" ;;',
    '    *"seed.js"*) [ -s site/.password ] && echo "seed saw the password file" ;;',
    '  esac',
    '  return 0 ;',
    '}',
    'sleep() { : ; }',
  ].join('\n');
  return spawnSync('bash', ['-c', `${fake}\nsource ${FUNCTIONS}\n${script}`], { encoding: 'utf8', env: { ...process.env, ...env } });
}

test('the server\'s account: one handle, administrator, with the workspace\'s password', () => {
  const r = bash('set_actual_budget_users ; for u in "${users[@]}" ; do n="user_${u}_name" ; r="user_${u}_role" ; echo "${!n}|${!r}" ; done');
  assert.strictEqual(r.status, 0, r.stderr);
  assert.deepStrictEqual(r.stdout.trim().split('\n'), ['administrator|administrator']);
});

test('adding the account sets the password through the seed in the container; cancelling holds the server; the password file is gone after', () => {
  const p = project('demo');
  fs.mkdirSync(path.join(p.dir, 'site'), { recursive: true });
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log };
  const add = bash('set_actual_budget_users ; add_actual_budget_users', env);
  assert.strictEqual(add.status, 0, add.stderr + add.stdout);
  assert.match(add.stdout, /signs in administrator/);
  assert.doesNotMatch(add.stdout + add.stderr, /dD\.123123ddd/, 'no password in the output');
  const cancel = bash('set_actual_budget_users ; cancel_actual_budget_users', env);
  assert.strictEqual(cancel.status, 0, cancel.stderr + cancel.stdout);
  assert.match(cancel.stdout, /signs in no account now/);
  const recorded = fs.readFileSync(log, 'utf8');
  assert.match(recorded, /ddev exec -d \/var\/www\/html\/site SERVER_URL=http:\/\/127\.0\.0\.1:5006 PASSWORD_FILE=\/var\/www\/html\/site\/\.password node seed\.js --password/);
  assert.match(recorded, /node seed\.js --hold/);
  assert.doesNotMatch(recorded, /dD\.123123ddd/, 'the password never goes on a command line');
  assert.ok(!fs.existsSync(path.join(p.dir, 'site', '.password')), 'the password file is removed');
});

test('a core that looks for the functions by the dashed name finds them (webship/workspace#1154)', () => {
  const p = project('demo');
  fs.mkdirSync(path.join(p.dir, 'site'), { recursive: true });
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  // As fun-users.sh does it: declare -f <verb>_${distribution_name}_users (dashes kept for the cancel), then calls it.
  const r = bash('distribution_name=actual-budget ; fn="${distribution_name//-/_}" ; for name in set_${fn}_users add_${fn}_users cancel_${fn}_users testing_configure_${fn} set_${distribution_name}_users add_${distribution_name}_users cancel_${distribution_name}_users testing_configure_${distribution_name} ; do declare -f "${name}" > /dev/null || { echo "no ${name}" ; exit 1 ; } ; done ; set_${distribution_name}_users ; add_${distribution_name}_users > /dev/null ; cancel_${distribution_name}_users', env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  assert.match(r.stdout, /signs in no account now/);
  assert.doesNotMatch(r.stdout + r.stderr, /drush/);
});

test('the account tools refuse a project that is not a budget server, and change nothing', () => {
  const p = project('drupal');
  const r = bash('set_actual_budget_users ; add_actual_budget_users', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /is not a budget server of this plugin/);
  assert.ok(!fs.existsSync(path.join(p.dir, 'site')));
});

test('the check tool reads the server from its web container: where it is, its files, its release, another release', () => {
  const p = project('demo');
  fs.mkdirSync(path.join(p.dir, 'site'), { recursive: true });
  const log = path.join(p.root, 'ddev.log');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1', DDEV_LOG: log, ADD_USERS: '', CANCEL_USERS: '', RELEASE: '', FILES: '', INFO: '', SAMPLE_BUDGET: '' };
  const fn = 'trim_project_name() { : ; } ;';
  const status = bash(`${fn} actual_budget_tool`, env);
  assert.strictEqual(status.status, 0, status.stderr + status.stdout);
  assert.match(status.stdout, /the app:\s+https:\/\/site1\.ddev\.site \(sync server 26\.12\.0\)/);
  assert.match(status.stdout, /its password:\s+the workspace's \(administrator\)/);
  fs.mkdirSync(path.join(p.dir, 'site', 'data'), { recursive: true });
  fs.writeFileSync(path.join(p.dir, 'site', 'data', '.held-password'), 'x');
  assert.match(bash(`${fn} actual_budget_tool`, env).stdout, /its password:\s+held/);
  const files = bash(`${fn} actual_budget_tool`, { ...env, FILES: 'yes' });
  assert.match(files.stdout, /^  Household Sample\n  Trip Planning\n$/m);
  const release = bash(`${fn} actual_budget_tool`, { ...env, RELEASE: '26.11.0' });
  assert.match(release.stdout, /is now on sync server 26\.12\.0/);
  const bad = bash(`${fn} actual_budget_tool`, { ...env, RELEASE: '26.1; rm -rf /' });
  assert.notStrictEqual(bad.status, 0);
  assert.match(bad.stdout, /is not one/);
  const recorded = fs.readFileSync(log, 'utf8');
  assert.match(recorded, /ddev exec curl -fsS 'http:\/\/127\.0\.0\.1:5006\/health'/);
  assert.match(recorded, /npm install --no-save --no-audit --no-fund '@actual-app\/sync-server@26\.11\.0' '@actual-app\/api@26\.11\.0'/);
  assert.doesNotMatch(recorded, /rm -rf/);
});

test('the check tool refuses a project that is not a budget server', () => {
  const p = project('drupal');
  const r = bash('trim_project_name() { : ; } ; actual_budget_tool', { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
  assert.notStrictEqual(r.status, 0);
  assert.match(r.stdout, /is not a budget server of this plugin/);
});

test('the builder refuses a bad name, a bad release, --add-users without --install and --sample-budget without --add-users, before it changes anything', () => {
  const p = project('demo');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', DDEV_LOG: path.join(p.root, 'ddev.log'), RELEASE: '', SAMPLE_BUDGET: '' };
  const fn = 'trim_project_name() { : ; } ; drop_database() { echo dropped ; } ; ddev_nodejs_version() { echo 24 ; } ; ddev_up() { : ; } ;';
  const users = bash(`${fn} actual_budget_build`, { ...env, PROJECT_NAME: 'site2', ADD_USERS: 'yes', INSTALL: '' });
  assert.notStrictEqual(users.status, 0);
  assert.match(users.stdout, /--add-users needs --install/);
  const sample = bash(`${fn} actual_budget_build`, { ...env, PROJECT_NAME: 'site2', INSTALL: 'yes', ADD_USERS: '', SAMPLE_BUDGET: 'yes' });
  assert.notStrictEqual(sample.status, 0);
  assert.match(sample.stdout, /--sample-budget needs --add-users/);
  const release = bash(`${fn} actual_budget_build`, { ...env, PROJECT_NAME: 'site2', INSTALL: 'yes', RELEASE: 'next; ls' });
  assert.notStrictEqual(release.status, 0);
  assert.match(release.stdout, /is not one/);
  const name = bash(`${fn} actual_budget_build`, { ...env, PROJECT_NAME: 'My_Site' });
  assert.notStrictEqual(name.status, 0);
  assert.match(name.stdout, /must be small letters, digits and dashes/);
  for (const r of [users, sample, release, name]) assert.doesNotMatch(r.stdout, /dropped/, 'nothing was dropped');
});

test('the builder writes the claim, the memory cap and the test site from a pack tarball or folder', () => {
  const p = project('demo');
  const src = fs.mkdtempSync(path.join(os.tmpdir(), 'actual-budget-pack-'));
  fs.mkdirSync(path.join(src, 'site'), { recursive: true });
  fs.writeFileSync(path.join(src, 'site', 'server.js'), '// front\n');
  fs.writeFileSync(path.join(src, 'site', 'seed.js'), '// seed\n');
  fs.writeFileSync(path.join(src, 'site', 'package.json'), '{}\n');
  const r = bash(`actual_budget_write_ddev_config "${p.dir}" site1.ddev.site && ACTUAL_BUDGET_STEPS_SOURCE="${src}" actual_budget_fetch_site "${p.dir}"`);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const claim = fs.readFileSync(path.join(p.dir, '.ddev', 'config.actual-budget.yaml'), 'utf8');
  assert.match(claim, /  - PORT=5006\n  - SERVER_PORT=5007\n  - ACTUAL_DATA_DIR=\/var\/www\/html\/site\/data/);
  assert.match(fs.readFileSync(path.join(p.dir, '.ddev', 'docker-compose.actual-budget-memory.yaml'), 'utf8'), /mem_limit: 1g/);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'site', 'server.js'), 'utf8'), '// front\n');
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'site', 'seed.js'), 'utf8'), '// seed\n');
});

test('the testing hook gives a budget server the pack, its account, the tags, its address and a first feature, once', () => {
  const p = project('demo');
  const env = { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' };
  const r = bash(`testing_configure_actual_budget "${p.dir}"`, env);
  assert.strictEqual(r.status, 0, r.stderr + r.stdout);
  const pkg = JSON.parse(fs.readFileSync(path.join(p.dir, 'package.json'), 'utf8'));
  assert.strictEqual(pkg.devDependencies['@webship-js/actual-budget-steps'], '^2.0.0');
  const cucumber = fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8');
  assert.match(cucumber, /'node_modules\/webship-js\/tests\/step-definitions\/\*\*\/\*\.js',.*\n\s+'node_modules\/@webship-js\/actual-budget-steps\/tests\/step-definitions\/\*\*\/\*\.js',/, 'the pack after webship-js');
  assert.match(cucumber, /tags: process\.env\.CUCUMBER_TAGS \|\| 'not @wip and not @must-fail',/);
  assert.match(cucumber, /budgetApp: \{ wait: Number\(process\.env\.BUDGET_APP_WAIT \|\| 30\) \},/);
  assert.match(cucumber, /administrator: \{ password: process\.env\.BUDGET_PASSWORD \|\| 'dD\.123123ddd' \},/);
  assert.match(cucumber, /process\.env\.LAUNCH_URL \|\| 'https:\/\/site1\.ddev\.site'/);
  assert.match(fs.readFileSync(path.join(p.dir, 'tests', 'features', 'budget-server.feature'), 'utf8'), /Given I sign in to the budget server as "administrator"/);
  const again = bash(`testing_configure_actual_budget "${p.dir}"`, env);
  assert.strictEqual(again.status, 0, again.stderr);
  assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), cucumber, 'the second run changes nothing in cucumber.js');
});

test('the testing hook leaves a project it did not build alone', () => {
  for (const kind of ['drupal', 'other-runtime'] as const) {
    const p = project(kind);
    const r = bash(`testing_configure_actual_budget "${p.dir}"`, { WORKSPACE_ROOT: p.root, WORKSPACE_SCRIPTS: p.scripts, doc_name: 'dev', PROJECT_NAME: 'site1' });
    assert.strictEqual(r.status, 0, r.stderr);
    assert.strictEqual(fs.readFileSync(path.join(p.dir, 'cucumber.js'), 'utf8'), SCAFFOLD);
    assert.strictEqual(r.stdout, '');
  }
});
