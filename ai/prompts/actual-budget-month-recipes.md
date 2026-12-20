Write scenarios for a month of a budget from what the app really shows: accounts, transactions, the budget page and reconciling, with the budgeting step pack.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Write the scenarios of the <accounts|transactions|budget page|reconcile|payees and rules|reports> part of the budget server <name> and run them
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site · container-based (DDEV by default)
# the password by handle of the users registry only; a suite never changes it; what a scenario writes goes in a budget file of its own; no platform name in a step phrase
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-tools-actual-budget.sh <name> --files
   the budget files of the server
2. In the browser: sign in, open the budget, walk the screens of that part: note the names of the accounts, categories, payees and the amounts shown
3. bash cmd-tools-testing.sh <name>
   the budgeting step pack, if it is not there yet
4. Write tests/features/<part>.feature with the phrases of the pack's README; start each scenario that changes something with I start a new budget file "..."
5. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/<file>.feature
6. bash cmd-tools-testing.sh <name> --run --path tests/features/<file>.feature

If a step does not match, find the real phrase; never invent one. If a run fails, read its message and hint before changing anything.
When the feature is green: how many scenarios and steps passed, and what the app showed that a person would miss.
"""
```
