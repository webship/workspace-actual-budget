#!/usr/bin/env bash

# The budgeting app of the Webship Workspace's projects (Actual Budget, the open-source personal finance app with its
# own sync server): build a budget server project (the sync server from npm, the web app it serves, its password and a
# made-up sample budget), check what a server holds and switch it to another release, and wire the budgeting step pack
# into its testing setup.
#
# Placed by `plugins.sh --install actual-budget` in core/scripts/plugins/actual-budget/functions/, where bootstrap
# sources it after the core's own functions. Everything runs in containers (DDEV by default: npm and node run in the
# project's web container), never on the host. Only the open-source app and made-up data: no account anywhere, no
# bank sync.
#
# A budget server is a generic DDEV project that the plugin claims with a file of its own
# (.ddev/config.actual-budget.yaml, written by the builder: the app's daemon, its port and its settings). The core's
# tools look for these names, with the dashes of the plugin's name turned into underscores, and
# (webship/workspace#1154) for the cancel with the dashes kept; both are defined:
#   set_actual_budget_users          the server's account          (cmd-tools-add-users.sh <project> actual-budget)
#   add_actual_budget_users          set the server password       (the same tool, and --add-users of the builder)
#   cancel_actual_budget_users       hold the server: it refuses the password (cmd-tools-cancel-users.sh <project> actual-budget)
#   testing_configure_actual_budget  the step pack in the testing stack (cmd-tools-testing.sh <project>)

# The step pack, and the release line it is required at. The test site the builder serves ships in that package
# (site/): the builder takes it from the release line below, or from the package tarball or folder
# ACTUAL_BUDGET_STEPS_SOURCE names.
readonly ACTUAL_BUDGET_STEPS_PACKAGE='@webship-js/actual-budget-steps';
readonly ACTUAL_BUDGET_STEPS_VERSION='^2.0.0';

# Where the app lives in the web container, and the port of the pack's front (the sync server takes the next one).
readonly ACTUAL_BUDGET_ROOT='/var/www/html';
readonly ACTUAL_BUDGET_PORT='5006';

# The server's account. The server has one password (several users need an OpenID provider, not used here): one
# role-named handle with the workspace's shared password. A suite reads it from the users registry
# (`I sign in to the budget server as "administrator"`). The password is configuration: a suite never changes it.
function set_actual_budget_users() {
  users=(administrator);
  local user ;
  for user in "${users[@]}" ; do
    printf -v "user_${user}_name" '%s' "${user}" ;
    printf -v "user_${user}_mail" '%s' "${user}@example.com" ;
    printf -v "user_${user}_password" '%s' 'dD.123123ddd' ;
    printf -v "user_${user}_role" '%s' "${user}" ;
  done
}
function set_actual-budget_users() { set_actual_budget_users "$@" ; }

# Is this folder a budget server of this plugin? The builder leaves .ddev/config.actual-budget.yaml in it.
function actual_budget_is_project() {
  [ -f "$1/.ddev/config.actual-budget.yaml" ] ;
}

# The folder of the project a tool was asked about, or say why not.
function actual_budget_project_path() {
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}";
  if [ ! -d "${project_path}" ] ; then
    echo "No project ${PROJECT_NAME} in ${WORKSPACE_ROOT}/${doc_name}." >&2 ;
    return 1 ;
  fi
  if [ ! -f "${project_path}/.ddev/config.yaml" ] ; then
    echo "${doc_name}/${PROJECT_NAME} is not a DDEV project." >&2 ;
    return 1 ;
  fi
  printf '%s' "${project_path}" ;
}

# Go to a budget server project, or say why not.
function actual_budget_enter_site() {
  local project_path ;
  project_path="$(actual_budget_project_path)" || return 1 ;
  if ! actual_budget_is_project "${project_path}" ; then
    echo "${doc_name}/${PROJECT_NAME} is not a budget server of this plugin (it has no .ddev/config.actual-budget.yaml)." ;
    return 1 ;
  fi
  cd "${project_path}" || return 1 ;
}

# The project's name as DDEV knows it (its address is https://<name>.ddev.site).
function actual_budget_site_name() {
  local name ;
  name="$(sed -n 's/^name:[[:space:]]*"\{0,1\}\([A-Za-z0-9._-]*\)"\{0,1\}[[:space:]]*$/\1/p' "$1/.ddev/config.yaml" | head -n 1)" ;
  printf '%s' "${name:-${PROJECT_NAME}}" ;
}

# The plugin's claim on the project, and what DDEV runs for it: the app as a daemon of the web container on port 5006
# (it installs the sync server from npm the first time), the router's ports 80 and 443 sent to it, its data in
# site/data. Also the memory cap of the web container.
function actual_budget_write_ddev_config() {
  local project_path="$1" host="$2" ;
  cat > "${project_path}/.ddev/config.actual-budget.yaml" <<YAMLEOF
# The claim of the workspace's budgeting plugin on this project (the budget server at https://${host}). Written by
# the builder of the workspace; build again rather than editing by hand.
web_extra_exposed_ports:
  - name: budget-app
    container_port: ${ACTUAL_BUDGET_PORT}
    http_port: 80
    https_port: 443
web_extra_daemons:
  - name: budget-app
    command: "bash -c 'cd ${ACTUAL_BUDGET_ROOT}/site && (test -d node_modules/@actual-app/sync-server || npm install --omit=dev --no-audit --no-fund) && exec node server.js'"
    directory: ${ACTUAL_BUDGET_ROOT}/site
web_environment:
  - PORT=${ACTUAL_BUDGET_PORT}
  - SERVER_PORT=$((ACTUAL_BUDGET_PORT + 1))
  - ACTUAL_DATA_DIR=${ACTUAL_BUDGET_ROOT}/site/data
YAMLEOF
  cat > "${project_path}/.ddev/docker-compose.actual-budget-memory.yaml" <<YAMLEOF
# The memory cap of the web container of this budget server (written by the builder of the workspace).
services:
  web:
    mem_limit: 1g
YAMLEOF
}

# The test site of the step pack (site/server.js, site/seed.js, site/package.json) into the project's site/ folder:
# from the tarball or folder ACTUAL_BUDGET_STEPS_SOURCE names, else from npm at the release line of this plugin (npm
# runs in the web container).
function actual_budget_fetch_site() {
  local project_path="$1" ;
  local files="site/server.js site/seed.js site/package.json" ;
  mkdir -p "${project_path}/site" ;
  if [ -n "${ACTUAL_BUDGET_STEPS_SOURCE:-}" ] && [ -d "${ACTUAL_BUDGET_STEPS_SOURCE}/site" ] ; then
    cp "${ACTUAL_BUDGET_STEPS_SOURCE}/site/server.js" "${ACTUAL_BUDGET_STEPS_SOURCE}/site/seed.js" "${ACTUAL_BUDGET_STEPS_SOURCE}/site/package.json" "${project_path}/site/" || return 1 ;
  elif [ -n "${ACTUAL_BUDGET_STEPS_SOURCE:-}" ] && [ -f "${ACTUAL_BUDGET_STEPS_SOURCE}" ] ; then
    tar -xzf "${ACTUAL_BUDGET_STEPS_SOURCE}" -C "${project_path}/site" --strip-components=2 $(printf 'package/%s ' ${files}) || return 1 ;
  else
    ddev exec "cd /tmp && rm -rf webship-js-actual-budget-steps-*.tgz && npm pack --silent '${ACTUAL_BUDGET_STEPS_PACKAGE}@${ACTUAL_BUDGET_STEPS_VERSION}' > /dev/null && tar -xzf webship-js-actual-budget-steps-*.tgz -C ${ACTUAL_BUDGET_ROOT}/site --strip-components=2 $(printf 'package/%s ' ${files}) && rm -f webship-js-actual-budget-steps-*.tgz" < /dev/null || return 1 ;
  fi
  [ -s "${project_path}/site/server.js" ] && [ -s "${project_path}/site/seed.js" ] \
    || { echo "The test site of ${ACTUAL_BUDGET_STEPS_PACKAGE} was not found." ; return 1 ; } ;
}

# A request to the app from its web container (no port of the host, no certificate): the answer's body on the
# output. Run in the project folder.
function actual_budget_get() {
  ddev exec "curl -fsS 'http://127.0.0.1:${ACTUAL_BUDGET_PORT}$1'" < /dev/null ;
}

# Wait until the app answers (the first start installs the sync server from npm). Run in the project folder.
function actual_budget_wait() {
  local i ;
  for i in $(seq 1 150) ; do
    actual_budget_get /health > /dev/null 2>&1 && return 0 ;
    sleep 2 ;
  done
  echo "The budget server did not answer: ddev logs -s web shows why." ;
  return 1 ;
}

# The pack's seed of the test site, in the web container (site/seed.js): no argument sets the password and makes the
# sample budget; --password sets the password only; --hold holds the server; --counts lists the budget files. The
# password reaches the container in a file only its owner reads, removed right after. Run in the project folder.
function actual_budget_seed() {
  local mode="${1:-}" project_path ; project_path="$(pwd)" ;
  set_actual_budget_users ;
  local v_pass="user_${users[0]}_password" ;
  ( umask 077 ; printf '%s' "${!v_pass}" > "${project_path}/site/.password" ) || return 1 ;
  ddev exec -d "${ACTUAL_BUDGET_ROOT}/site" "SERVER_URL=http://127.0.0.1:${ACTUAL_BUDGET_PORT} PASSWORD_FILE=${ACTUAL_BUDGET_ROOT}/site/.password node seed.js ${mode}" < /dev/null ;
  local status=$? ;
  rm -f "${project_path}/site/.password" ;
  return ${status} ;
}

# Build a budget server project from nothing: a generic DDEV project with no database; with --install the sync server
# served as a daemon; with --add-users its password; with --sample-budget the made-up sample budget too.
function actual_budget_build() {
  trim_project_name ;
  local host="${PROJECT_NAME}.ddev.site" ;
  local project_path="${WORKSPACE_ROOT}/${doc_name}/${PROJECT_NAME}" ;

  if [ "${ADD_USERS}" == 'yes' ] && [ "${INSTALL}" != 'yes' ] ; then
    echo "--add-users needs --install: the password belongs to the budget server." ;
    exit 1 ;
  fi
  if [ "${SAMPLE_BUDGET}" == 'yes' ] && [ "${ADD_USERS}" != 'yes' ] ; then
    echo "--sample-budget needs --add-users: the sample budget is made with the server password." ;
    exit 1 ;
  fi
  if [ -n "${RELEASE}" ] && ! [[ "${RELEASE}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$|^latest$ ]] ; then
    echo "The release ${RELEASE} is not one: give it as 26.12.0, or latest. Nothing was changed." ;
    exit 1 ;
  fi
  if [ ${#PROJECT_NAME} -gt 40 ] || ! [[ "${PROJECT_NAME}" =~ ^[a-z0-9][a-z0-9-]*$ ]] ; then
    echo "The project name ${PROJECT_NAME} must be small letters, digits and dashes (its address and its containers take it). Nothing was changed." ;
    exit 1 ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name} || exit 1 ;

  # A project of the same name goes first, with its containers and volumes.
  drop_database ;
  rm -rf "${PROJECT_NAME}" ;
  mkdir -p "${PROJECT_NAME}/site" ;
  cd "${project_path}" || exit 1 ;

  # A generic project: the web container runs no web server of its own; the router sends the project's address to the
  # app.
  ddev config --project-type=generic --webserver-type=generic --docroot="" --project-name=${PROJECT_NAME} \
    --omit-containers=db --nodejs-version=$(ddev_nodejs_version) < /dev/null || exit 1 ;
  actual_budget_write_ddev_config "${project_path}" "${host}" || exit 1 ;
  ddev_up start -y < /dev/null || exit 1 ;

  if [ "${INSTALL}" == 'yes' ] ; then
    echo "The budget server of ${ACTUAL_BUDGET_STEPS_PACKAGE}." ;
    actual_budget_fetch_site "${project_path}" || { echo "The test site could not be fetched from ${ACTUAL_BUDGET_STEPS_PACKAGE}." ; exit 1 ; } ;
    if [ -n "${RELEASE}" ] ; then
      ddev exec -d "${ACTUAL_BUDGET_ROOT}/site" "npm install --omit=dev --no-audit --no-fund > /dev/null && npm install --no-save --no-audit --no-fund '@actual-app/sync-server@${RELEASE}' '@actual-app/api@${RELEASE}' > /dev/null" < /dev/null || exit 1 ;
    fi
    # The daemon started before the site was there: start it again (it installs the server), then wait for it.
    ddev exec "supervisorctl restart webextradaemons:budget-app > /dev/null 2>&1 || true" < /dev/null ;
    actual_budget_wait || exit 1 ;
    if [ "${SAMPLE_BUDGET}" == 'yes' ] ; then
      actual_budget_seed || exit 1 ;
    elif [ "${ADD_USERS}" == 'yes' ] ; then
      actual_budget_seed --password || exit 1 ;
    fi
  fi

  echo "${doc_name} ${PROJECT_NAME} has been built." ;
  if [ "${INSTALL}" == 'yes' ] ; then
    echo "The budget server: https://${host} ($(actual_budget_versions))." ;
    if [ "${ADD_USERS}" == 'yes' ] ; then
      echo "Its password: the workspace's (the account administrator)$([ "${SAMPLE_BUDGET}" == 'yes' ] && echo '; the sample budget "Household Sample", made up')." ;
    else
      echo "No password yet: the first visit shows the server's first-run setup; cmd-tools-actual-budget.sh ${PROJECT_NAME} --add-users sets the workspace's." ;
    fi
  else
    echo "The project only (built without --install): no server." ;
  fi
  users=() ;

  if [ "${LAUNCH}" == 'yes' ] ; then
    ddev launch ;
  fi

  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The release of the sync server the project runs (run in the project folder).
function actual_budget_versions() {
  local version ;
  version="$(ddev exec "node -p \"require('${ACTUAL_BUDGET_ROOT}/site/node_modules/@actual-app/sync-server/package.json').version\"" < /dev/null 2>/dev/null | tr -d '\r\n')" ;
  if [ -n "${version}" ] ; then
    echo "sync server ${version}" ;
  else
    echo "the server is not installed" ;
  fi
}

# Install another release of the sync server (and the API package of the same release) in the project, then start
# the app again. Run in the project folder.
function actual_budget_set_release() {
  local release="$1" ;
  if ! [[ "${release}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$|^latest$ ]] ; then
    echo "The release ${release} is not one: give it as 26.12.0, or latest." ;
    return 1 ;
  fi
  ddev exec -d "${ACTUAL_BUDGET_ROOT}/site" "npm install --no-save --no-audit --no-fund '@actual-app/sync-server@${release}' '@actual-app/api@${release}' > /dev/null" < /dev/null || return 1 ;
  ddev exec "supervisorctl restart webextradaemons:budget-app > /dev/null 2>&1 || true" < /dev/null ;
  actual_budget_wait || return 1 ;
  echo "The budget server of ${PROJECT_NAME} is now on $(actual_budget_versions)." ;
}

# Set the server password (the workspace's): the first time, or given back after a cancel.
function add_actual_budget_users() {
  actual_budget_enter_site || return 1 ;
  local user ;
  for user in "${users[@]}" ; do
    echo " ---------------------------------------------------------------- ";
    echo "      User name: ${user}";
    echo " ================================================================= ";
  done
  actual_budget_seed --password > /dev/null || { echo "The server password of ${PROJECT_NAME} was not set: is the server running?" ; return 1 ; } ;
  echo "The budget server of ${PROJECT_NAME} signs in ${users[*]} (the workspace's password)." ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}
function add_actual-budget_users() { add_actual_budget_users "$@" ; }

# Hold the server: its password becomes a long random one kept in the project (site/data/.held-password, only its
# owner reads it), so the server refuses the workspace's password until the accounts are added again.
function cancel_actual_budget_users() {
  actual_budget_enter_site || return 1 ;
  actual_budget_seed --hold > /dev/null || { echo "The budget server of ${PROJECT_NAME} was not held: is the server running?" ; return 1 ; } ;
  echo "The budget server of ${PROJECT_NAME} signs in no account now." ;
  cd ${WORKSPACE_ROOT}/${doc_name};
}
# cmd-tools-cancel-users.sh looks for the cancel by the plugin's name with its dashes (webship/workspace#1154).
function cancel_actual-budget_users() { cancel_actual_budget_users "$@" ; }

# What cmd-tools-actual-budget.sh does for a budget server: the first of --files, --info, --release, --add-users,
# --cancel-users, --sample-budget that was asked for; with none of them, where the server is and what it holds.
function actual_budget_tool() {
  trim_project_name ;
  actual_budget_enter_site || exit 1 ;
  local project_path ; project_path="$(pwd)" ;
  local host ; host="$(actual_budget_site_name "${project_path}").ddev.site" ;

  if [ "${ADD_USERS}" == 'yes' ] || [ "${CANCEL_USERS}" == 'yes' ] ; then
    set_actual_budget_users ;
    if [ "${ADD_USERS}" == 'yes' ] ; then add_actual_budget_users ; else cancel_actual_budget_users ; fi
    exit $? ;
  fi

  if ! ddev describe -j 2>/dev/null | grep -q '"status":"running"' ; then
    ddev start -y < /dev/null || exit 1 ;
  fi
  actual_budget_wait > /dev/null || { echo "The budget server of ${PROJECT_NAME} is not answering: ddev logs -s web shows why." ; exit 1 ; } ;

  if [ "${FILES}" == 'yes' ] ; then
    actual_budget_seed --counts | sed -n 's/^file /  /p' ;
  elif [ "${SAMPLE_BUDGET}" == 'yes' ] ; then
    actual_budget_seed || exit 1 ;
  elif [ "${INFO}" == 'yes' ] ; then
    actual_budget_versions ;
  elif [ -n "${RELEASE}" ] ; then
    actual_budget_set_release "${RELEASE}" || exit 1 ;
  else
    local held="the workspace's (administrator)" ;
    [ -f "${project_path}/site/data/.held-password" ] && held="held: the workspace's is refused (cmd-tools-actual-budget.sh ${PROJECT_NAME} --add-users)" ;
    echo "${doc_name}/${PROJECT_NAME}: the budget server (${PROJECT_NAME})" ;
    echo "  the app:      https://${host} ($(actual_budget_versions))" ;
    echo "  its password: ${held}" ;
    echo "  its data:     site/data (the server's files and the budget files)" ;
  fi
  cd ${WORKSPACE_ROOT}/${doc_name};
}

# The step pack in the testing stack of a budget server. The core's testing_configure calls this in the project
# folder once webship-js is scaffolded and before the dependencies are installed, for every project; a project this
# plugin did not build is left alone. The server gets the pack, the tags, its account in the users registry, its
# address and a first feature.
#
# Every part is skipped when it is already there, so a second run adds what the first missed and never resets a suite.
function testing_configure_actual_budget() {
  local project_path="$1";
  actual_budget_is_project "${project_path}" || return 0 ;
  if [ ! -f "${project_path}/cucumber.js" ] || [ ! -f "${project_path}/package.json" ] ; then
    echo "  Budget server: cucumber.js is not here yet — run the testing setup again once webship-js is scaffolded." ;
    return 1 ;
  fi

  echo "Adding the budgeting step pack (${ACTUAL_BUDGET_STEPS_PACKAGE} ${ACTUAL_BUDGET_STEPS_VERSION}).";
  local registry="" user v_pass ;
  set_actual_budget_users ;
  for user in "${users[@]}" ; do
    v_pass="user_${user}_password";
    registry="${registry}${user}|${!v_pass}"$'\n' ;
  done
  users=() ;
  local site_name ; site_name="$(actual_budget_site_name "${project_path}")" ;

  python3 - "${project_path}" "${ACTUAL_BUDGET_STEPS_PACKAGE}" "${ACTUAL_BUDGET_STEPS_VERSION}" "${registry}" "https://${site_name}.ddev.site" <<'PYEOF' || return 1
import json, re, sys

project, pack, version, registry, address = sys.argv[1:6]

# package.json: the pack as a dev dependency, at the release line this plugin was proven on.
pkg_file = project + '/package.json'
pkg = json.load(open(pkg_file))
if pack not in pkg.get('dependencies', {}) and pack not in pkg.get('devDependencies', {}):
    pkg.setdefault('devDependencies', {})[pack] = version
    open(pkg_file, 'w').write(json.dumps(pkg, indent=4) + '\n')
    print('  package.json: %s %s' % (pack, version))

cucumber_file = project + '/cucumber.js'
src = open(cucumber_file).read()
before = src

if ('node_modules/%s/' % pack) not in src:
    line = "'node_modules/%s/tests/step-definitions/**/*.js'," % pack
    core = re.search(r"^([ \t]*)'node_modules/webship-js/tests/step-definitions/[^']*',.*$", src, re.M)
    opening = re.search(r"^([ \t]*)require:[ \t]*\[[ \t]*$", src, re.M)
    if core:
        src = src[:core.end()] + '\n' + core.group(1) + line + src[core.end():]
    elif opening:
        src = src[:opening.end()] + '\n' + opening.group(1) + '  ' + line + src[opening.end():]
    else:
        sys.exit("  cucumber.js has no require list this can add to. Add this line to it:\n    " + line)
    print('  cucumber.js: the step definitions of %s' % pack)

world = re.search(r"^([ \t]*)worldParameters:[ \t]*\{[ \t]*$", src, re.M)
if not world:
    sys.exit("  cucumber.js has no worldParameters block to add the budget server's settings to.")
pad = world.group(1) + '  '
additions = []
if not re.search(r"^[ \t]*budgetApp:", src, re.M):
    additions += [
        pad + "// The budget app: how long a step waits for it (seconds).",
        pad + "budgetApp: { wait: Number(process.env.BUDGET_APP_WAIT || 30) },",
    ]
    print('  cucumber.js: the budget app (wait 30 s)')
if not re.search(r"^[ \t]*users:[ \t]*\{", src, re.M):
    rows = [r.split('|') for r in registry.splitlines() if r.strip()]
    additions += [
        pad + "// The server's account (cmd-tools-actual-budget.sh --add-users): `I sign in to the budget server as \"<handle>\"`.",
        pad + "users: {",
    ]
    for handle, password in rows:
        additions.append(pad + "  %s: { password: process.env.BUDGET_PASSWORD || '%s' }," % (handle, password))
    additions.append(pad + "},")
    print('  cucumber.js: the users registry (%s)' % ', '.join(r[0] for r in rows))
if additions:
    src = src[:world.end()] + '\n' + '\n'.join(additions) + src[world.end():]

if not re.search(r"^[ \t]*tags:", src, re.M):
    default = re.search(r"^([ \t]*)default:[ \t]*\{[ \t]*$", src, re.M)
    if default:
        pad = default.group(1) + '  '
        block = [
            pad + "// The pack's assertions that must fail are no part of a normal run.",
            pad + "tags: process.env.CUCUMBER_TAGS || 'not @wip and not @must-fail',",
        ]
        src = src[:default.end()] + '\n' + '\n'.join(block) + src[default.end():]
        print('  cucumber.js: the tags that keep the assertions that must fail out of a normal run')
# The address the suite opens when LAUNCH_URL is not set: the placeholder of the scaffold becomes the server's.
placeholder = "process.env.LAUNCH_URL || 'http://localhost:8080'"
if placeholder in src:
    src = src.replace(placeholder, "process.env.LAUNCH_URL || '%s'" % address)
    print('  cucumber.js: the address of the budget server (%s)' % address)

if src != before:
    open(cucumber_file, 'w').write(src)
PYEOF

  # A first feature for the server, when it has none yet.
  local feature="${WORKSPACE_SCRIPTS}/plugins/actual-budget/site.feature" ;
  if [ -f "${feature}" ] && [ ! -f "${project_path}/tests/features/budget-server.feature" ] ; then
    mkdir -p "${project_path}/tests/features" && cp "${feature}" "${project_path}/tests/features/budget-server.feature" \
      && echo "  tests/features/budget-server.feature: a first feature for the budget server" ;
  fi
}
function testing_configure_actual-budget() { testing_configure_actual_budget "$@" ; }
