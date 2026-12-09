# 4. Apex actions: rules in code, not in the prompt

The agent has two data actions, both invocable Apex in `force-app/main/default/classes/`.

## ApplicationSummaryAction

- `@InvocableMethod(label='Get Loan Application Summary')`, input `applicationName` (for example `LA-0004`).
- Looks the application up through `LoanApplicationSelector`, which queries `WITH USER_MODE`: the agent sees only what the running user is allowed to see.
- Returns `isSuccess`, `errorMessage`, `errorType` (`MISSING_INPUT`, `NOT_FOUND`) and the facts: `loanType`, `loanAmount`, `creditScore`, `debtToIncome`, `missingDocuments` (`None` when blank), `riskRating`, `status`.
- Bulk-safe: one query for all requested names, responses in request order.

## PolicyCheckAction

- `@InvocableMethod(label='Run Loan Policy Check')`, same input.
- Thresholds are constants in the class, not in any prompt:
  - `MAX_DEBT_TO_INCOME = 43` (percent, at most)
  - `MIN_CREDIT_SCORE = 680` (at least)
- Returns `PASS`, `FAIL` or `NO DATA` per rule, the actual values, the limits, `rulesFailed`, and a one-line `summary` with no approve or decline wording.

Why this matters: the model never does the arithmetic and cannot "round up" 47.9% to pass. A rule change is a code change with tests and a review, not a prompt edit.

## Tests

| Class | Tests | Covers |
| --- | --- | --- |
| `ApplicationSummaryActionTest` | 11 | all fields, name case and spaces, not found, blank and null input, `None` when nothing is missing, each record keeps its own documents, whitespace reads `None`, bulk (251 records, answers in request order), empty request list, selector with no names |
| `PolicyCheckActionTest` | 8 | demo values fail both rules, exactly at the boundaries (43%, 680) passes, just over fails, missing values report `NO DATA`, summary never contains decision words, bad names, empty request list, bulk (251) |

`TestDataFactory` builds records for both.

```bash
sf apex run test --class-names ApplicationSummaryActionTest --class-names PolicyCheckActionTest \
  --result-format human --code-coverage --wait 10 --target-org agentforce
```

## Permissions

The running user needs Apex class access to both classes (`Underwriter_Assist_Agent` permission set). Without it, the agent runtime withholds the actions (`NO_USER_ACCESS` in the trace) and the model may answer without data.

## Wiring them into the agent

In `Underwriter_Assist.agent` each action is declared with `target: "apex://ClassName"` and inputs / outputs named exactly like the `@InvocableVariable` fields, then listed under `reasoning.actions` with `with applicationName = ...`.

**With Claude Code:** *"Wire ApplicationSummaryAction and PolicyCheckAction into Underwriter_Assist.agent with target apex://ClassName, action definitions named get_application_summary and run_policy_check. Validate."*

Next: [5. Preview and debug](05-preview-and-debug.md)
