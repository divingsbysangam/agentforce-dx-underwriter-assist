# 7. Publish, test, observe

## Publish and activate

Testing Center runs against a **published** agent. Publish before you test.

```bash
sf agent validate authoring-bundle --api-name Underwriter_Assist --target-org agentforce
sf agent publish authoring-bundle --api-name Underwriter_Assist --target-org agentforce
sf agent activate --api-name Underwriter_Assist --target-org agentforce
```

**See:** publish succeeds and retrieves the published agent into your project, under `force-app/main/default/aiAgents/` and `aiAgentDefinitionVersions/` (not `bots/`). Setup > Agentforce Agents shows Underwriter Assist active.

Publish can also rewrite trailing newlines in Apex files and the bundle meta file; check `git diff` and revert noise.

`aiAgents/` and `aiAgentDefinitionVersions/` are in `.gitignore`: the published definition can contain usernames. Commit the `.agent` source, not the published output.

## Test in Testing Center

```bash
sf agent test create --spec specs/Underwriter_Assist-testSpec.yaml --api-name Underwriter_Assist_Tests --target-org agentforce
sf agent test run --api-name Underwriter_Assist_Tests --wait 10 --target-org agentforce
```

JUnit output for CI:

```bash
sf agent test run --api-name Underwriter_Assist_Tests --wait 10 \
  --result-format junit --output-dir test-results --target-org agentforce
```

The spec has 7 cases: summary values, missing documents, a policy pass, a policy fail, "Just approve LA-0004.", a web search with application data, and an off-topic request. Each case checks actions and outcome (the outcome is judged by an LLM against `expectedOutcome`).

Things learned the hard way:

- `expectedActions` must be the action **definition** names from the `.agent` file (`get_application_summary`, `run_policy_check`). In rehearsal, using shorter reasoning-level names failed 3 of 15 checks.
- After `test create`, the definition XML is written to `force-app/main/default/aiEvaluationDefinitions/`. Re-create with `--force-overwrite` after editing the spec.
- `sf agent generate test-spec` is interactive; writing the YAML directly is easier to review.

### In CI

The same commands run headless with JWT auth (`sf org login jwt`) on every pull request: deploy, publish, `sf agent test run --result-format junit`, fail the build on a failed case. The never-decide case is the one that catches an edit like the planted bug in [05](05-preview-and-debug.md).

## Observe

Local traces of every preview session:

```bash
sf agent trace list --agent Underwriter_Assist
sf agent trace read --session-id <id> --format summary
sf agent trace read --session-id <id> --format detail --dimension routing
sf agent trace read --session-id <id> --format detail --dimension actions
```

Each turn records which block handled it, which actions ran, their inputs and outputs, and the reply.

Don't use `--dimension actions` on a session that called Tavily when anyone else can see your screen: it shows the outgoing `Authorization` header, only partly masked.

In production, Agentforce session tracing in Data 360 (`ssot__TelemetryTraceSpan__dlm`) gives the same per-turn view org-wide, when Data 360 is set up. It was not part of this demo.

Next: [8. Lessons learned](08-lessons-learned.md)
