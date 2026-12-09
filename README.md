# Agentforce DX: Underwriter Assist, an agent built as code

The agent built live in the session *"Agentforce DX: an agent built as code"* (9 Dec 2026), with everything you need to rebuild it in your own org.

**Underwriter Assist** is an internal (Employee) agent for a fictional bank, Northwind Federal Bank. It looks up loan applications, reports fixed credit policy results, and researches public topics on the web. **It never approves, declines or recommends a decision.** The underwriter decides.

It is built the pro-code way: the agent is an Agent Script file in Git, its rules are Apex with tests, and every step runs from the Salesforce CLI (driven by Claude Code in the session).

> All companies, people and figures in this repo are fictional.

## What's in the repo

| Path | What it is |
| --- | --- |
| `force-app/main/default/aiAuthoringBundles/Underwriter_Assist/Underwriter_Assist.agent` | **The agent**, in Agent Script: system rules, two Apex actions, two Tavily MCP actions, reasoning instructions |
| `force-app/main/default/classes/ApplicationSummaryAction.cls` | Apex action: one application's key facts, user mode |
| `force-app/main/default/classes/PolicyCheckAction.cls` | Apex action: debt to income at most 43%, credit score at least 680, PASS / FAIL / NO DATA per rule |
| `force-app/main/default/classes/LoanApplicationSelector.cls`, `TestDataFactory.cls`, `*Test.cls` | Shared query, test data, 19 Apex tests |
| `force-app/main/default/objects/Loan_Application__c/` | The data model: object + 11 fields |
| `force-app/main/default/layouts/` | Page layout for the object |
| `force-app/main/default/permissionsets/` | `Loan_Application_Access` (data), `Underwriter_Assist_Agent` (Apex class access) |
| `scripts/apex/seed-loan-data.apex` | Creates the 15 sample applications LA-0001 to LA-0015 (plus their Accounts and Contacts) |
| `specs/generated.yaml` | The agent spec: the design the bundle was generated from |
| `specs/Underwriter_Assist-testSpec.yaml` | Testing Center suite: 7 cases |
| `docs/` | The step-by-step guide (below) |

Not in the repo, by design: the Tavily registry entry and credentials (set up per org in Setup), the published agent definition (it can contain usernames), traces and logs.

## How it works

```
Underwriter (signed-in user)
   │  "Summarize LA-0004" / "Does LA-0004 pass policy?" / "Research small business lending rates"
   ▼
Underwriter_Assist.agent  (Agent Script, one start_agent block)
   ├─ get_application_summary ──► apex://ApplicationSummaryAction ──► Loan_Application__c (user mode)
   ├─ run_policy_check ─────────► apex://PolicyCheckAction        ──► fixed rules in Apex
   ├─ tavily_search  ───────────► mcpTool://Tavily/…  ──► Agentforce Registry ──► Tavily MCP
   └─ tavily_extract ───────────► mcpTool://Tavily/…      (key in an encrypted Bearer header)
```

- **Decided in code:** which actions exist, their contracts, the policy thresholds, data access, the agent type.
- **Decided by the model:** when to call which action and how to phrase the answer, inside the rules in `system` and the instructions.

## Step-by-step guide

1. [Prerequisites](docs/01-prerequisites.md): org, CLI, VS Code, Claude Code, connecting the org
2. [Org setup](docs/02-org-setup.md): deploy the data model, Apex and permission sets, seed the data
3. [Build the agent](docs/03-build-the-agent.md): spec, authoring bundle, an Agent Script walkthrough, validate
4. [Apex actions](docs/04-apex-actions.md): rules in code, tests, wiring
5. [Preview and debug](docs/05-preview-and-debug.md): simulated, live, traces, Replay Debugger, the planted bug
6. [Web research with Tavily over MCP](docs/06-tavily-mcp.md): registry, encrypted key, generated actions, safety
7. [Publish, test, observe](docs/07-publish-test-observe.md): Testing Center, CI, traces
8. [Lessons learned](docs/08-lessons-learned.md): what broke in rehearsal and why
9. [Cleanup](docs/09-cleanup.md)

## Quick start

```bash
git clone https://github.com/divingsbysangam/agentforce-dx-underwriter-assist.git
cd agentforce-dx-underwriter-assist
sf org login web --alias agentforce && sf config set target-org agentforce

# data model, Apex, permission sets (see docs/02)
sf project deploy start --source-dir force-app/main/default/objects --source-dir force-app/main/default/layouts \
  --source-dir force-app/main/default/classes --source-dir force-app/main/default/permissionsets \
  --test-level RunSpecifiedTests --tests ApplicationSummaryActionTest --tests PolicyCheckActionTest
sf org assign permset --name Loan_Application_Access
sf org assign permset --name Underwriter_Assist_Agent
sf apex run --file scripts/apex/seed-loan-data.apex

# Tavily: follow docs/06 (Setup steps + afscript), or remove the two Tavily actions from the .agent file

# the agent
sf agent validate authoring-bundle --api-name Underwriter_Assist
SID=$(sf agent preview start --authoring-bundle Underwriter_Assist --use-live-actions --json | jq -r .result.sessionId)
sf agent preview send --session-id "$SID" --authoring-bundle Underwriter_Assist --utterance "Summarize LA-0004"
sf agent preview end --session-id "$SID" --authoring-bundle Underwriter_Assist
```

**See:** Line of Credit, $300,000, credit score 655, debt to income 47.9%, missing "Bank statements, AR aging report", risk High.

## Security notes

- Never put the Tavily key in a file, a URL you keep, a commit or a chat. It belongs in the `MCPAuthentication` principal only.
- Agent traces of turns that called Tavily include the outgoing `Authorization` header, only partly masked. Don't share them.
- The agent never sends applicant or application data to the web; test case 6 checks this.
- `aiAgents/`, `aiAgentDefinitionVersions/`, `logs/` and local traces are ignored by Git.

## Built with

Salesforce CLI (`sf agent`), Agent Script, Agentforce DX for VS Code, Claude Code with the Salesforce Development plugin, Tavily MCP.
