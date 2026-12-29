---
name: sdlc-init
description: Scaffold a new project repository with a standard folder structure (src, infra, deploy, script, spec, GitHub Actions), without any app code. Use when the user asks to initialize, bootstrap, set up, or scaffold a new project or repository.
---

# SDLC init

Create the folder structure of a new repository, where each kind of file has one place. Do not write application code or scripts. The only CI workflow and Bicep are the examples copied from `resources/`.

## Inputs

Ask the user for anything you cannot infer from the request or the existing repository.

| Placeholder | Meaning | Example |
| --- | --- | --- |
| `<project-name>` | Project name, kebab-case | `my-project` |
| `<project-abbr>` | Short code the user provides, used in resource names | `<project-abbr>` until the user gives one |
| Components | Names of the folders under `src/` | `api`, `web` |
| Environment mode | `environmentMode`: `single` for no GitHub environments and repository secrets, `env` for a GitHub environment and secrets per environment | `single` unless the user wants environments |

Never invent `<project-abbr>`. Leave the placeholder in place until the user supplies a value.

## Structure

```
<project-name>/
  .github/workflows/      CI workflows, with 10-infra.yml copied from resources/
  .mcp.json               copied from resources/.mcp.json
  .sdlc/                  project settings, created by the sdlc-config skill
  AGENTS.md               copied from resources/AGENTS.md, so agents read the rules
  deploy/                 deployment scripts
  docs/sdlc/rules.md      copied from resources/rules.md
  infra/                  main.bicep and main.bicepparam, copied from resources/
                          (baseline: Log Analytics workspace and Application Insights)
  script/                 local helper scripts
  spec/                   data contracts (schemas and examples)
  src/<component>/        one folder per component
  test/<component>.Tests/ tests, added with each app by the app-*-init skills
  .gitignore              copied from resources/.gitignore
  README.md
```

If the user names no components, create `src/` only.

## Rules

- Never overwrite an existing file. Add what is missing and report what was skipped.
- Put an empty `.gitkeep` in each folder that has no other file, because Git does not track empty folders.
- Never write secrets, subscription IDs, tenant IDs or client IDs into tracked files. The exceptions are the `oauthClientId` in `.mcp.json`, which is Microsoft's public Work IQ client and is needed to sign in, and the subscription ID in `AZURE_CREDENTIALS_KEYVAULT` in `.sdlc/config.json`.
- Do not create application code, dependency manifests, tests, scripts, or other Bicep files and workflows.

## Steps

1. Inspect the target folder and collect the inputs above.
2. Create the folders in the structure above, then use the `sdlc-config` skill to create `.sdlc/config.json` with the inputs.
3. Copy `resources/rules.md` from this skill's folder to `docs/sdlc/rules.md`. Replace `<project-name>`, and `<project-abbr>` if the user gave a value. Do not overwrite an existing file. Then copy `resources/AGENTS.md` to `AGENTS.md` in the repository root; if it exists and does not mention `docs/sdlc/rules.md`, append that line.
4. Copy `resources/.mcp.json` from this skill's folder to `.mcp.json` in the repository root, as-is. If the file exists, add the missing servers to its `mcpServers` object instead of overwriting it. The servers are remote GitHub (which `gh-repo-init` uses to create the repository), Microsoft Learn, and Work IQ (Microsoft 365 data, needs a work account that the tenant allows).
   - Do not create `.vscode/mcp.json`, which is deprecated. If the project already has one, leave it and tell the user to migrate it to `.mcp.json`.
   - If only `.github/mcp.json` exists, also copy its servers into the new `.mcp.json`, because Copilot CLI ignores `.github/mcp.json` when `.mcp.json` is beside it.
5. Copy `resources/10-infra.yml` from this skill's folder to `.github/workflows/10-infra.yml`, as-is. In `env` mode, add `environment: <defaultEnvironment>` to its `deploy` job. Do not overwrite an existing file.
6. Copy `resources/main.bicep` and `resources/main.bicepparam` from this skill's folder to `infra/`, as-is. The param file reads the abbreviation from `.sdlc/config.json`. Do not overwrite existing files, and skip both if either exists.
7. Copy `resources/.gitignore` from this skill's folder to `.gitignore` in the repository root. If the file exists, append the missing entries instead of overwriting it. Then create `README.md`.
8. Run the checks below and report the results. Tell the user that `10-infra` needs `deploy/deploy.ps1` and an `AZURE_CREDENTIALS` secret before it can run, and that the `sdlc-az-deploy` skill sets these up.
9. If the folder has no `origin` remote, use the `gh-repo-init` skill next to create a private GitHub repository and connect the folder, unless the user does not want one.

## Content guidance

- `README.md`: the project name and purpose, the folder table, and a note that the project rules are in `docs/sdlc/rules.md`.

## Checks

- Check that every folder in the structure exists.
- Run `az bicep build-params --file infra/main.bicepparam --stdout`, if the Azure CLI is available.
- Search for leftover `<...>` placeholders you were not meant to keep, such as `<project-abbr>` after the user gave a value.
- Check that `AGENTS.md`, `.mcp.json`, `.sdlc/config.json` and `docs/sdlc/rules.md` exist and that the JSON parses.
- Check `git status` to confirm no secret or local settings file is tracked.
