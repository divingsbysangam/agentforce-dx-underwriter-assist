# 1. Prerequisites

## Salesforce org

- An org with **Agentforce turned on**. A Developer Edition org works; this project was built in one.
- Check: Setup > Agentforce Agents shows a **New Agent** button. If not, turn on Einstein and Agentforce in Setup first.
- You need permission to deploy metadata, create permission sets and register MCP servers (System Administrator is simplest for a demo org).

## Tools on your machine

| Tool | Why | Check |
| --- | --- | --- |
| Salesforce CLI (`sf`) 2.x | Every step: deploy, agent generate, preview, publish, test, traces | `sf --version` |
| VS Code + Salesforce Extension Pack | Editing, Apex Replay Debugger | `code --version` |
| Agentforce DX VS Code extension (`salesforce.salesforcedx-vscode-agents`) | Simulation and Live Test panels, Agent Tracer | Extensions view |
| Claude Code + the **Salesforce Development** plugin | Drives the build from prompts (optional; every step also has a plain command) | `claude --version`, then `/plugin` |
| Java 11+ | Required by the Apex language server and Replay Debugger | `java -version` |
| GitHub CLI (`gh`) | Optional, to fork or publish your own copy | `gh --version` |

## Optional: Tavily

A Tavily API key from [app.tavily.com](https://app.tavily.com) if you want the web research part ([06-tavily-mcp.md](06-tavily-mcp.md)). The agent works without it once you remove the two Tavily actions.

## Connect the org

```bash
git clone https://github.com/divingsbysangam/agentforce-dx-underwriter-assist.git
cd agentforce-dx-underwriter-assist
sf org login web --alias agentforce
sf config set target-org agentforce
sf org display --target-org agentforce   # Connected Status: Connected
```

Every command in these docs uses the alias `agentforce`. Use your own alias if you prefer.

Next: [2. Org setup](02-org-setup.md)
