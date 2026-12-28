# AGENTS.md

Copilot plugin marketplace with SDLC skills and agents. The plugin is in `plugins/agent/`; the catalog is `.github/plugin/marketplace.json`.

## Keep it simple and precise

Applies to code, skills, agents, templates, docs and replies.

- Do only what was asked. No extra features, files, options or abstractions.
- Prefer editing an existing file over adding one.
- Write short, direct sentences. State each rule once. Cut filler and long notes.
- Be specific: exact names, paths and commands.
- Comment only where the code needs clarification.

## Repo rules

- A skill is `plugins/agent/skills/<name>/SKILL.md` with `name` and `description` frontmatter. `name` matches the folder.
- Files a skill copies into a project go in its `resources/`. Name project manifests `*.template`.
- `resources/modules/web-app.bicep` is identical in `app-dotnet-init` and `app-node-init`. Change both.
- When the plugin changes, bump `version` in both `plugins/agent/plugin.json` and `.github/plugin/marketplace.json`.
- When a skill or agent is added, renamed or removed, update `README.md`.
- Never commit secrets, subscription IDs, tenant IDs or client IDs.
