# AGENTS.md

Copilot plugin marketplace with SDLC skills and agents. The plugin is in `plugins/agent/`; the catalog is `.github/plugin/marketplace.json`.

## Keep it simple and precise

Applies to code, skills, agents, templates, docs and replies.

- Write short, direct sentences. State each rule once. Cut filler and long notes.
- Be specific: exact names, paths and commands.
- Comment only where the code needs clarification.

## Repo rules

- A skill is `plugins/agent/skills/<name>/SKILL.md` with `name` and `description` frontmatter. `name` matches the folder.
- Files a skill copies into a project go in its `resources/`. Name project manifests `*.template`.
- `app-node-init` uses `app.bicep` and `modules/web-app.bicep` from `app-dotnet-init/resources`. Keep one copy.
- When the plugin changes, bump `version` in both `plugins/agent/plugin.json` and `.github/plugin/marketplace.json`.
- When a skill or agent is added, renamed or removed, update `README.md` and [Skills](#skills). When a skill's options change, update [Skills](#skills).
- Never commit secrets, subscription IDs, tenant IDs or client IDs. The one exception is the subscription ID in the default `AZURE_CREDENTIALS_KEYVAULT`.

## Skills

Listed in process order. Only run the steps the project needs.

| Step | Skill | Does | Options |
| --- | --- | --- | --- |
| 1. Set up | `sdlc-init` | Scaffolds the project folders, `AGENTS.md`, baseline Bicep (Log Analytics, Application Insights) and `10-infra` workflow | Project name, abbreviation, components under `src/` |
| 1. Set up | `sdlc-config` | Saves project settings in `.sdlc/config.json` | Description, environment mode (`single` default, or `env`), environments (default `dev`), resource group, region, variables |
| 1. Set up | `gh-repo-init` | Creates a private GitHub repository and connects the folder | Owner: your account or an organization |
| 2. Define | `pdlc-doc` | Writes business requirements in `docs/00-business.md` | Business document only, or with the `sdlc-doc` files |
| 3. Build | `app-dotnet-init` | Adds a .NET 10 web app with tests, its Bicep, deployment script and workflow | App name; plan SKU (new plan is `B1`) |
| 3. Build | `app-node-init` | Same for Node.js 24 with Express 5 | App name; plan SKU (new plan is `B1`) |
| 3. Build | `iac-bicep` | Adds or consolidates Bicep, with one deployment script and workflow | Modules: `log`, `network`, `storage`, `cosmos`, `web-app`, `vm` or your own; `main.<env>.bicepparam` per extra environment (none by default) |
| 3. Build | `sdlc-dev` | Builds a change and runs all apps locally; no commit or deployment | The feature or fix |
| 4. Deploy | `sp-az-mcap-init` | For MCAP subscriptions: records their rules in the project's `AGENTS.md` | None |
| 4. Deploy | `sdlc-az-deploy` | Deploys locally, sets up GitHub, then runs and verifies the workflows | Environment; service principal (default `sp-github-01`), Key Vault holding its credential (default `kv-mcm`) |
| 4. Deploy | `sdlc-az-rbac` | Gives the GitHub service principal Contributor and User Access Administrator (no privileged roles) on the resource group | Environment; resource group; service principal (default `sp-github-01`) |
| 4. Deploy | `sdlc-dev-cloud` | Builds and tests a change locally, commits, pushes, and watches the workflow runs until they succeed (needs `sdlc-az-deploy` setup) | The feature or fix |
| 5. Document | `sdlc-doc` | Updates requirement, design, current state and future state in `docs/` | None |
| Separate | `ws-init` | Sets up a local-only workspace for documents and presentations, instead of steps 1–5 | Workspace name, helper apps under `src/` |
| Separate | `ws-goal` | Starts a workspace task in `output/<yyyy-mm-dd>-<goal>/goal.md` | Goal name, purpose, questions, deliverables |
| Separate | `ws-input` | Builds `input/kb/` from `input/raw/`, Work IQ and product documentation | Goal (default latest) |
| Separate | `ws-output` | Writes answers with reasoning, and draft responses, into the goal folder | Goal (default latest) |

Agent `ag-sdlc-init` runs step 1.
