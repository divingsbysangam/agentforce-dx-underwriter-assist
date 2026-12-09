# 9. Cleanup

Remove what you built, in this order.

## The agent and its tests

1. Deactivate: `sf agent deactivate --api-name Underwriter_Assist --target-org agentforce`
2. Delete the test definition (a destructive deploy of `AiEvaluationDefinition:Underwriter_Assist_Tests`, or ask Claude Code to do it).
3. Delete the agent in **Setup > Agentforce Agents > Underwriter Assist > row menu > Delete**.
   A metadata delete of a published agent fails with "setup object in use", because preview and test sessions reference it. Setup's delete worked.

## Tavily

Setup > Agentforce Registry > delete `Tavily`. Then check Named Credentials (both tabs), Agentforce Assets > Actions and Permission Sets for anything Tavily left behind. Rotate or revoke the key in your Tavily account.

## Data

To re-run the seed script, delete the loan applications first (it refuses to run while any exist):

```bash
sf apex run --target-org agentforce <<'EOF'
delete [SELECT Id FROM Loan_Application__c];
EOF
```

The seeded Accounts and Contacts stay; delete them by name if you want a clean org.

## Everything else

The Apex classes, permission sets and the `Loan_Application__c` object can be removed with a destructive deploy, Apex first (the classes reference the object).

## Local files

`.sfdx/agents/` holds local preview traces, and `logs/` any debug logs. Both are ignored by Git. Delete them before sharing your machine or screen: traces can contain part of the Tavily key, and logs contain your org username.
