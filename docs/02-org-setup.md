# 2. Org setup: data model, Apex actions, permissions, sample data

This puts everything the agent depends on into your org. The agent itself comes later ([03](03-build-the-agent.md)).

## What gets deployed

| Component | Type | Purpose |
| --- | --- | --- |
| `Loan_Application__c` | Custom object (auto-number name `LA-{0000}`) | The loan applications the agent reads |
| 11 fields: `Account__c`, `Primary_Applicant__c`, `Loan_Type__c`, `Loan_Amount__c`, `Status__c`, `Credit_Score__c`, `Debt_To_Income__c` (percent), `Submitted_Date__c`, `Last_Status_Change__c`, `Missing_Documents__c`, `Risk_Rating__c` | Custom fields | Facts the agent summarizes and checks |
| `Loan_Application__c-Loan Application Layout` | Page layout | Viewing records in the UI |
| `Loan_Application_Access` | Permission set | Read access to the object and fields |
| `ApplicationSummaryAction` | Invocable Apex | Agent action: returns one application's key facts, querying in user mode |
| `PolicyCheckAction` | Invocable Apex | Agent action: fixed rules, debt to income at most 43%, credit score at least 680, PASS / FAIL / NO DATA per rule |
| `LoanApplicationSelector` | Apex | Shared query, user mode |
| `TestDataFactory`, `ApplicationSummaryActionTest`, `PolicyCheckActionTest` | Apex tests | Coverage and behavior checks |
| `Underwriter_Assist_Agent` | Permission set | Apex class access for whoever the agent runs as |

The agent bundle (`force-app/main/default/aiAuthoringBundles/`) is deployed separately in step 3, because it references the Tavily actions that only exist after [06](06-tavily-mcp.md).

## Steps

```bash
# 1. Deploy the data model, Apex and permission sets (not the agent bundle yet)
sf project deploy start \
  --source-dir force-app/main/default/objects \
  --source-dir force-app/main/default/layouts \
  --source-dir force-app/main/default/classes \
  --source-dir force-app/main/default/permissionsets \
  --test-level RunSpecifiedTests \
  --tests ApplicationSummaryActionTest --tests PolicyCheckActionTest \
  --target-org agentforce

# 2. Give yourself access (the agent runs as the signed-in user, see below)
sf org assign permset --name Loan_Application_Access --target-org agentforce
sf org assign permset --name Underwriter_Assist_Agent --target-org agentforce

# 3. Seed the 15 fictional applications (LA-0001 to LA-0015)
sf apex run --file scripts/apex/seed-loan-data.apex --target-org agentforce

# 4. Check
sf data query --query "SELECT Name, Loan_Amount__c, Credit_Score__c, Debt_To_Income__c, Missing_Documents__c, Risk_Rating__c FROM Loan_Application__c WHERE Name = 'LA-0004'" --target-org agentforce
```

**See:** LA-0004 with 300000, 655, 47.9, "Bank statements, AR aging report", High.

The seed script refuses to run if any `Loan_Application__c` records exist, so the auto-numbers always start at LA-0001.

## Who the agent runs as

This agent is an **Employee agent** (`agent_type: "AgentforceEmployeeAgent"` in the `.agent` file). It runs as the signed-in user, so each underwriter who uses it needs:

| Permission set | Gives |
| --- | --- |
| `Loan_Application_Access` | Read access to the loan data |
| `Underwriter_Assist_Agent` | Access to the two Apex action classes |
| `Tavily_Perm_Set` (created in [06](06-tavily-mcp.md)) | Access to the Tavily credential, for web research |

Without Apex class access the action is silently withheld at runtime. In rehearsal the agent then invented a $1.2M loan, and the trace showed `NO_USER_ACCESS`. See [08-lessons-learned.md](08-lessons-learned.md).

Next: [3. Build the agent](03-build-the-agent.md)
