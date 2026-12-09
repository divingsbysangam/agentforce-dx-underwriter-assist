# 8. Lessons learned (rehearsal and session)

Each one cost time once. The fix is in the repo.

| What happened | Why | Fix |
| --- | --- | --- |
| The agent invented a $1.2M loan and said the policy check passed | The user the agent ran as had no access to the Apex classes. The runtime withheld both actions (`NO_USER_ACCESS` in the trace) and the model answered anyway | Permission set `Underwriter_Assist_Agent` with class access; system rule "Only state values that an action returned" |
| "Summarize LA-0004" got "Please give me the application name, such as LA-0004" | The instructions used LA-0004 as an example. When the user typed exactly that, the model read it as the placeholder | No real record names as examples in instructions; say what a name looks like and to call the action when one is given |
| A Tavily action validated, started a preview, and was never called | It was hand-written. The runtime gave the agent no tools (`enabled_tools: []`) and logged no reason | Generate MCP actions with `sf agent mcp asset afscript` |
| Agentforce Registry couldn't reach Tavily | The registry has no API-key option and Tavily needs a key | Register with the key in the URL, then move it to an encrypted principal and a `Bearer` header ([06](06-tavily-mcp.md)) |
| `sf agent mcp fetch` failed after moving the key | The `Authorization` custom header hadn't been saved | Add the header on the external credential; check with fetch |
| Part of the Tavily key showed up in trace output | Traces record the outgoing `Authorization` header, only partly masked | Never share traces of Tavily turns; rotate the key after setup |
| `sf agent test create` failed with "BotVersion not found" | Testing Center needs a published agent | Publish and activate before creating tests |
| 3 of 15 test checks failed although the agent was right | The spec used reasoning-level action names | Use action definition names in `expectedActions` |
| Deleting the published agent with a metadata delete failed ("setup object in use") | Preview and test sessions reference its planner | Delete the test definition, then delete the agent in Setup > Agentforce Agents |
| A one-line instruction edit made the agent recommend "Decline" | Prompt text can change behavior that matters | Keep decisions out of the agent, keep rules in Apex, and test the refusal on every change |

Next: [9. Cleanup](09-cleanup.md)
