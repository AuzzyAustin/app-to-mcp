# App to MCP

An [Agent Skill](https://agentskills.io) for turning an existing app into an MCP server that an agent can use as
fully as a human user (parity), then optimising it so one call does several of the user's steps.

It works for desktop apps, web apps and SaaS platforms. It covers:

- checking the app's terms, sign-in and access levels before anything is built;
- finding the app's entry points;
- mapping parity with a scored register of user actions;
- building tools in the app's own vocabulary;
- cutting calls using logs of real agent runs;
- shaping the server's descriptions, instructions and tool list.

## Use

Once it is installed, ask for the job and the agent loads the skill. For example:

- "Build an MCP server for this app, with parity to what I can do in its UI."
- "Score this MCP server against what users do in the app, and list the gaps."
- "Agents take too many calls with these tools. Cut them."

In Claude Code you can also call it by name: `/app-to-mcp:app-to-mcp`.

## Install

Claude Code:

```
/plugin marketplace add AuzzyAustin/app-to-mcp
/plugin install app-to-mcp@app-to-mcp
```

Other agents (Codex, Cursor, Gemini CLI, GitHub Copilot and more):

```
npx skills add AuzzyAustin/app-to-mcp
```

GitHub CLI 2.90 or later (`gh skill` is in preview):

```
gh skill install AuzzyAustin/app-to-mcp app-to-mcp
```

claude.ai: zip the `skills/app-to-mcp` folder, with the folder itself at the top of the ZIP, and upload it
under Customize > Skills.

By hand: copy `skills/app-to-mcp` into your agent's skills folder, such as `~/.claude/skills/`.

## Layout

```
.claude-plugin/marketplace.json               this repo as a one-plugin marketplace
.claude-plugin/plugin.json                    the plugin manifest
.github/workflows/hygiene.yml                 CI: runs the hygiene check on every push and pull request
CONTRIBUTING.md                               what may go in the repository, and how to check it
scripts/check-hygiene.sh                      the hygiene check for personal and machine-local data
skills/app-to-mcp/SKILL.md                    the skill
```

## Note

The skill has the agent read an app's licence and terms before it touches the app, and keep to them. It is not
legal advice.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md) for what may go in the repository and the check CI runs.

## Licence

MIT. See [LICENSE](LICENSE).
