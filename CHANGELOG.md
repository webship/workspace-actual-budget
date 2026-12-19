# Changelog

## 1.0.0 (2026-12-20)

- First release: the budget server builder (`cmd-actual-budget-project.sh`: the sync server of Actual Budget from npm,
  behind the front of `@webship-js/actual-budget-steps`, in a generic DDEV project, with its password, the made-up
  sample budget and `--release <release>`), its check tool (`cmd-tools-actual-budget.sh`: where the app is, the budget
  files, the release and another one, the sample budget, the password), the four user functions the core calls (with
  the dashed names too, webship/workspace#1154), the testing hook that wires the step pack, the account and a first
  feature into the server's tests, and the AI items: the agents `actual-budget-site-builder` and
  `actual-budget-tester`, the skill `actual-budget-scenarios`, the command `/actual-budget-test` and two prompts.
