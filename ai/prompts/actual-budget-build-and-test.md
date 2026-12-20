Build a budget server project with its password and the sample budget in a sites folder and prove the budgeting steps with its first webship-js feature.

The launch command below is for Claude Code, the default; the text between the triple quotes can be given to another AI CLI as it is.

```
claude --permission-mode bypassPermissions """
Build the budget server project named <name> with its password and the sample budget in this sites folder and test it with webship-js
# ~/workspace/<dev|test|sandboxes|demos> · https://<name>.ddev.site · container-based (DDEV by default)
# the builder deletes a project of the same name first: stop if <name> is a project somebody still needs
# a generic project with no database (the web container capped at 1 GB, about 300 MB on disk): check free -g and df -h / first
# nothing on the host: the server runs in the project's web container; made-up accounts, payees and amounts only
# a feature to write or a run to read: the book Automated Functional Testing Recipes first (its README.md, then the matching chapter), from .claude/automated-functional-testing-recipes/ in the project, ~/.claude/automated-functional-testing-recipes/ or https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes

1. bash cmd-actual-budget-project.sh <name> --install --add-users --sample-budget
   (the sync server, its password for the account administrator, the sample budget "Household Sample")
2. bash cmd-tools-actual-budget.sh <name>
   tell me the release of the server and its address
3. bash cmd-tools-actual-budget.sh <name> --files
4. bash cmd-tools-testing.sh <name>
   webship-js, the budgeting step pack, the users registry and tests/features/budget-server.feature
5. bash cmd-tools-testing.sh <name> --dry-run --path tests/features/budget-server.feature
6. bash cmd-tools-testing.sh <name> --run --path tests/features/budget-server.feature

If a command fails, show the line that failed and stop. Do not retry with other flags.
When the feature is green: the address, the release of the server, how many scenarios and steps passed.
Then ask me whether to keep the project or remove it with: bash cmd-tools-remove.sh <name>
"""
```
