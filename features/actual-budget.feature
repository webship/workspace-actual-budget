Feature: The budgeting plugin on the dashboard
  Once the plugin is activated and installed, the sites folders offer the budget server builder and its check
  tool, each AI folder lists the items of its kind the plugin ships, and Settings lists the plugin.

  # Settings lists every plugin that was added; the package and what the plugin ships are on its own page.
  Scenario: Settings lists the plugin, and its own page names its package and what it ships
    Given I am on "/settings"
     Then I should see "Budget server"
     When I go to "/settings/plugin/actual-budget"
     Then I should see "@webship.co/workspace-actual-budget"
      And I should see "cmd-actual-budget-project.sh"
      And I should see "cmd-tools-actual-budget.sh"
      And I should see "actual-budget-tester"

  Scenario: A sites folder offers the budget server builder
    Given I am on "/dev"
     Then "option[value='cmd-actual-budget-project.sh']" should be attached

  # The AI folders are searched by name: with every plugin on, a folder lists more than one page of items.
  Scenario: The AI Agents folder lists the agents the plugin ships
    Given I am on "/ai-agents?q=actual-budget-"
     Then I should see "actual-budget-site-builder"
      And I should see "actual-budget-tester"

  Scenario: The AI Skills folder lists the skill the plugin ships
    Given I am on "/ai-skills?q=actual-budget-scenarios"
     Then I should see "actual-budget-scenarios"

  Scenario: The AI Commands folder lists the command the plugin ships
    Given I am on "/ai-commands?q=actual-budget-test"
     Then I should see "actual-budget-test"

  Scenario: The AI Prompts folder lists the prompts the plugin ships
    Given I am on "/ai-prompts?q=actual-budget-"
     Then I should see "actual-budget-build-and-test"
      And I should see "actual-budget-month-recipes"
