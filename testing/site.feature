Feature: The budget server signs in, opens its sample budget and keeps a new one
  As the owner of the budget server project
  I want the app to sign in with the server password, open the sample budget and keep a new budget file
  So that a build that came out broken is caught before anything else is tested

  # Placed by the workspace's testing setup as a starting point: it is yours to change.
  # The account is the server's (cmd-tools-actual-budget.sh --add-users), by handle in the users registry of cucumber.js.
  # It passes on a project built with --install --add-users --sample-budget.

  @critical
  Scenario: Sign in and open the sample budget
    Given I sign in to the budget server as "administrator"
    Then the budget files list should show "Household Sample"
    When I open the budget file "Household Sample"
    Then the open budget file should be "Household Sample"
    And the account "Home Investment" should have a balance of "12,000.00"

  Scenario: The sample budget's month
    Given I sign in to the budget server as "administrator"
    When I open the budget file "Household Sample"
    Then the budget should show this month
    And the category "Rent" should have "1,200.00" budgeted
    And the category "Groceries" should have "400.00" budgeted

  Scenario: A new budget file with an account and a transaction, taken away after the scenario
    Given I sign in to the budget server as "administrator"
    And I start a new budget file "Server Check"
    When I add the account "Everyday Checking" with a balance of "1,000.00"
    And I add a transaction:
      | payee    | Corner Grocer |
      | category | Food          |
      | payment  | 20.00         |
    Then the account "Everyday Checking" should have a balance of "980.00"

  Scenario: Sign out
    Given I sign in to the budget server as "administrator"
    When I sign out of the budget server
    Then I should be on the sign-in page of the budget server
