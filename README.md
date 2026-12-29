# agent-sdlc-bundle

A Copilot plugin marketplace that provides agent skills and agents for the software development lifecycle (SDLC).

## Contents

- `plugins/agent/`: the `agent` plugin
  - `skills/`:
    - `sdlc-init`, which scaffolds a project's folder structure (`src`, `infra`, `deploy`, `script`, `spec`, GitHub Actions), with `AGENTS.md` pointing to the project rules and a Log Analytics workspace and Application Insights as the baseline Bicep
    - `ws-init`, which sets up a local-only workspace for document and presentation work (`input/raw`, `input/kb`, `output`, `src/<app>`), with a local Git repository that is never pushed
    - `ws-goal`, which starts a task in the workspace, with its purpose and questions in `output/<yyyy-mm-dd>-<goal>/goal.md`
    - `ws-input`, which builds the Markdown knowledge base in `input/kb` from the files in `input/raw`, Work IQ and product documentation
    - `ws-output`, which writes the answers, with reasoning and evidence, and draft responses into the task's folder
    - `gh-repo-init`, which creates a private GitHub repository named after the local folder with the GitHub MCP server, and connects the folder to it
    - `sdlc-config`, which keeps the project's settings (name, abbreviation, description, environment mode, resource groups, variables) in `.sdlc/config.json`
    - `app-dotnet-init`, which creates a starter .NET web app for App Service in `src/<app-name>`, with a test project, its resources added to the project's Bicep, a deployment script and a GitHub Actions workflow
    - `app-node-init`, which does the same for a Node.js (Express) web app
    - `iac-bicep`, which consolidates a project's Bicep, infrastructure scripts and workflows into `infra/main.bicep`, Bicep param files, modules, one deployment script and one workflow
    - `sdlc-az-deploy`, which deploys the Bicep locally, sets the `AZURE_CREDENTIALS` GitHub secret from Key Vault (default `kv-mcm`), and runs and verifies the GitHub Actions workflows
    - `sdlc-az-rbac`, which gives the GitHub service principal Contributor and User Access Administrator (no privileged roles) on the resource group
    - `sdlc-dev`, which builds a change and runs the whole project locally to test, without committing or deploying
    - `sdlc-dev-cloud`, which builds and tests a change locally, then commits, pushes and watches the GitHub Actions runs, fixing failures
    - `sp-az-mcap-init`, which records the MCAP subscription rules (no API keys, one-day `SecurityControl=Ignore` tag) in the project's `AGENTS.md`
    - `pdlc-doc`, which keeps the product's business requirements in `docs/00-business.md`, then uses `sdlc-doc` when needed
    - `sdlc-doc`, which creates and updates the requirement, solution design, current state and future state files in `docs/`, based on the implementation and recent development
  - `agents/`: `ag-sdlc-init`, which sets up a new project with the `sdlc-init`, `sdlc-config` and `gh-repo-init` skills
- `.github/plugin/marketplace.json`: marketplace catalog

## Install

Copilot CLI:

```
copilot plugin marketplace add qkfang/agent-sdlc-bundle
copilot plugin install agent@agent-sdlc-bundle
```

Local testing from a clone:

```
copilot plugin install ./plugins/agent
```

To enable the plugin for every contributor in another repo, commit `.github/copilot/settings.json`:

```json
{
  "extraKnownMarketplaces": {
    "agent-sdlc-bundle": {
      "source": { "source": "github", "repo": "qkfang/agent-sdlc-bundle" }
    }
  },
  "enabledPlugins": {
    "agent@agent-sdlc-bundle": true
  }
}
```

## Adding a skill

1. Create `plugins/agent/skills/<name>/SKILL.md` with `name` and `description` frontmatter. The `name` must match the directory name.
2. Bump `version` in `plugins/agent/plugin.json` and in `.github/plugin/marketplace.json`.