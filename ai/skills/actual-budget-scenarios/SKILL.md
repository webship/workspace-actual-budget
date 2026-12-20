---
name: actual-budget-scenarios
description: Write webship-js scenarios for a budgeting app (Actual Budget) from phrases that exist — the budgeting step pack's steps by area (signing in, budget files, accounts, transactions with splits, imports and reconciling, the budget page, categories and groups, payees, rules, schedules, reports and settings), the handle of the users registry, the traps found in the real app, and three features that pass on a budget server built with its password and the sample budget. Use when writing or fixing a budgeting scenario, checking a month of a budget, or turning a manual look at the app into a feature.
---

# actual-budget-scenarios

Scenarios for a budgeting app, in a container-based workspace (DDEV by default), with webship-js and
`@webship-js/actual-budget-steps` once `bash cmd-tools-testing.sh <site>` set the project up. Every phrase below exists in
the pack or in webship-js; a scenario names no platform. A server to practise on: `bash cmd-actual-budget-project.sh
<name> --install --add-users --sample-budget`.

## Signing in and budget files

```gherkin
Given I sign in to the budget server as "administrator"
When I sign in to the budget server with the password "not-the-password"
Then the sign-in should be refused with "Invalid password"
When I sign out of the budget server
Then I should be on the sign-in page of the budget server
Then the budget files list should show "Household Sample"
When I open the budget file "Household Sample"
Then the open budget file should be "Household Sample"
When I start a new budget file "Scratch Budget"
When I go back to the budget files list
```

A scenario that changes something starts its own budget file (`I start a new budget file "…"`): the pack deletes it
from the server after the scenario. The sample budget is only read.

## Accounts

```gherkin
When I add the account "Everyday Checking" with a balance of "1,500.00"
And I add the off-budget account "Pension" with a balance of "8000"
When I open the account "Everyday Checking"
Then the account "Everyday Checking" should have a balance of "1,500.00"
And the "On budget" total should be "1,500.00"
When I close the account "Holiday Fund" moving its balance to "Everyday Checking"
Then the account "Holiday Fund" should be closed
```

## Transactions (of the open account)

```gherkin
When I add a transaction:
  | payee    | Corner Grocer |
  | category | Food          |
  | payment  | 86.40         |
When I add a split transaction:
  | payee        | category | payment |
  | Market Stall |          | 50.00   |
  |              | Food     | 30.00   |
  |              | General  | 20.00   |
Then the account should list a transaction:
  | payee   | Corner Grocer |
  | payment | 86.40         |
When I change the notes of the transaction with the payee "Corner Grocer" to "Milk and bread"
And I categorise the transaction with the payee "Corner Grocer" as "Food"
Then the transaction with the payee "Market Stall" should be split into:
  | category | payment |
  | Food     | 30.00   |
  | General  | 20.00   |
And the budget should report no uncategorized transactions
When I import 3 transactions from the file "tests/fixtures/bank-statement.csv" into the account
When I reconcile the account with a bank balance of "1,003.49"
Then the account should be all reconciled
When I lock the reconciled transactions
Then the transaction with the payee "Example Refund" should be reconciled
```

## The budget page, categories and groups

```gherkin
When I switch to the "Budget" page
When I budget "300.00" for the category "Food"
Then the category "Food" should have "300.00" budgeted
And the category "Food" should have "260.00" as balance
And the amount to budget should be "550.00"
When I go to the next month of the budget
Then the budget should show next month
When I turn on the overspending rollover of the category "Food"
Then the category "Food" should roll over overspending
When I add the category group "Hobbies"
And I add the category "Paints" to the group "Hobbies"
When I rename the category "Paints" to "Brushes"
When I remove the category "Brushes" from the budget
Then the budget should list the category group "Usual Expenses"
```

## Payees, rules and schedules

```gherkin
Then the payees list should show "Corner Grocer"
When I rename the payee "Corner Shop" to "Corner Grocer"
And the payee "City Transit" should have 1 rule
When I add a rule setting the category to "Bills" when the payee is "Bright Power Co"
Then the rules list should show a rule "payee is Bright Power Co" that does "set category to Bills"
When I add a schedule "Gym" paying "35.00" to "Fit Club" from the account "Everyday Checking"
Then the schedules list should show a schedule:
  | name   | Gym   |
  | amount | 35.00 |
```

## Reports and settings

```gherkin
When I switch to the "Reports" page
Then the reports page should show the "Net Worth" card
And the "Net Worth" report card should show "24,287.30"
When I open the "Cash Flow" report from its card
Then the report should show "Income:"
When I switch to the "General" page
Then the settings should show the "Formatting" section
When I choose "1.000,33" for the formatting option "Number format"
Then the formatting option "Number format" should be "1.000,33"
```

## Traps found in the real app

- The server refuses every sign-in from an address for 15 minutes after five wrong passwords: one refused sign-in per
  suite at most.
- The app needs a cross-origin isolated page: a browser flag such as `--disable-web-security` stops it ("Fatal Error").
- A payee or a category typed in a transaction is taken from its list when the cell is left with Tab.
- An imported transaction is cleared; one entered by hand is not.
- Closing an account with no transactions deletes it.
- The budget page shows the month of its month bar; a new budget opens on this month.
- Amounts are compared as numbers, in the number format of the budget ("1.500,00" after "1.000,33").

## Examples

Three whole features that pass on a server built with `--install --add-users --sample-budget`:

- `examples/accounts-and-transactions.feature`: payments and deposits, changes, a split, imports and reconciling;
- `examples/budget-page.feature`: the sample month, assigning money, overspending, rollover, categories and groups;
- `examples/payees-rules-schedules.feature`: payees, a rule that categorises, a schedule.

The bank files the imports read ship in the step pack (`node_modules/@webship-js/actual-budget-steps/tests/fixtures/`).

## The book

For any automated functional testing in this work (a Gherkin feature, a step definition, choosing a
step, a test run and its failures), read the book *Automated Functional Testing Recipes* first.

- **Where.** Use the first that exists: `.claude/automated-functional-testing-recipes/` in the project,
  `~/.claude/automated-functional-testing-recipes/` (installed by webship/webship-js-ai-agent,
  webship/webship-js-skills or webship/ai-agents), or
  https://github.com/webship/webship-js-ai-agent/tree/2.0.x/automated-functional-testing-recipes
- **How.** Its `README.md` first, then the chapter that matches the task (one file per chapter,
  named by its subject), not the single complete file.
- **Which wins.** The installed webship-js package and the step pack are the source of truth for
  step phrasing. When they differ from the book, follow them and say so.
- **For a budgeting app.** Start with `ch10-authentication-authorization.md` (signing in, and the refusals),
  `ch27-testing-spa.md` (an app that keeps its data in the browser), `ch18-hooks-lifecycle.md` (the budget file a scenario makes, deleted after it) and
  `ch07-waiting-dynamic-content.md` (waiting on the app's own signals, never on the clock).
