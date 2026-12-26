---
name: sdlc-init
description: Scaffold a new project repository with a standard folder structure (src, infra, deploy, script, spec, GitHub Actions). Use when the user asks to initialize, bootstrap, set up, or scaffold a new project or repository.
---

# SDLC init

Create a repository layout where each kind of file has one place, and where GitHub Actions runs the same scripts a developer runs locally.

## Inputs

Ask the user for anything you cannot infer from the request or the existing repository.

| Placeholder | Meaning | Example |
| --- | --- | --- |
| `<project-name>` | Project name, kebab-case | `my-project` |
| `<project-abbr>` | Short code the user provides, used in resource names | `<project-abbr>` until the user gives one |
| `<location>` | Azure region | `<location>` until the user gives one |
| Components | Each application or service under `src/` | `api`, `web` |

Never invent `<project-abbr>` or `<location>`. Leave the placeholder in place until the user supplies a value.

## Structure

```
<project-name>/
  .github/workflows/      one workflow per deployable component, plus infra
  .vscode/mcp.json        copied from resources/mcp.json
  docs/sdlc/rules.md      copied from resources/rules.md
  deploy/                 scripts that create Azure resources and publish each component
  infra/                  Bicep template, parameter file, and modules
  script/                 helpers that run a component on this computer
  spec/                   data contracts (schemas and examples) and a README
  src/<component>/        one folder per component, each self-contained
  .gitignore
  README.md
```

Add only the components the user asks for. Each `src/<component>/` has its own dependency manifest and `test/` folder, and imports nothing from another component.

## Rules

- Never overwrite an existing file. Add what is missing and report what was skipped.
- Every folder must contain at least one file, because Git does not track empty folders.
- Never write secrets, subscription IDs, tenant IDs or client IDs into tracked files. Use GitHub secrets, Key Vault, or an untracked `.env` file.
- Workflows only run tests and call `deploy/*.ps1`. Deployment logic lives in the scripts.
- Resource names use `<type>-<project-abbr>`, for example `rg-<project-abbr>`, `func-<project-abbr>`, `web-<project-abbr>`. Storage accounts take no hyphens.
- PowerShell scripts use PowerShell 7, set `$ErrorActionPreference = 'Stop'`, build paths from `$PSScriptRoot`, and check `$LASTEXITCODE` after each native command.
- Comment only where the code needs clarification.

## Steps

1. Inspect the target folder and collect the inputs above.
2. Copy `resources/rules.md` from this skill's folder to `docs/sdlc/rules.md` in the target repository, as-is. Do not overwrite an existing file.
3. Create the root files: `.gitignore`, `README.md`, and the `infra/` and `deploy/` folders.
4. Create each selected component under `src/`, with its workflow and its publish script in `deploy/`.
5. Create `script/` and `spec/` with at least one real file each.
6. Run the checks below and report the results.

## Content guidance

- `.gitignore`: ignore dependency folders (`node_modules/`, `.venv/`), build output (`dist/`), local settings (`local.settings.json`, `.env`, `.env.*` except `.env.template`), and `.azure/`.
- `infra/main.bicep`: wire modules together and expose the outputs the scripts need. Keep one module per concern. Put the region in `main.bicepparam`, and the scripts read it from there.
- `deploy/deploy.ps1`: create the resource group if needed, then run `az deployment group create` with `main.bicep` and `main.bicepparam`.
- `deploy/publish-<component>.ps1`: build a copy in a temporary folder so local dependencies stay untouched, install, build, prune dev dependencies, then deploy the package.
- `.github/workflows/<nn>-<component>.yml`: number the files in deploy order (`10-infra`, `20-<component>`, and so on). Each runs on pushes to `main` that touch its own paths and on manual dispatch. Each runs the tests, logs in with `azure/login`, then calls its deploy script.
- `.vscode/mcp.json`: copy `resources/mcp.json` from this skill's folder as-is. It starts the GitHub MCP server. Do not overwrite an existing file, and if one exists, merge the `github` server into it.
- `spec/README.md`: a table of the files in `spec/` with a one-line description each.
- `README.md`: the project name and purpose, the folder table, setup steps, and one section per component.

## Checks

Run only the checks that apply to the components created, and report any that could not run. Do not deploy unless the user asks.

- `az bicep build-params --file infra/main.bicepparam --stdout` for the infrastructure.
- `npm test` for each Node component, and `python -m unittest discover -s test` for each Python component.
- Parse each `.ps1` file with `[System.Management.Automation.Language.Parser]::ParseFile`.
- Search for leftover `<...>` placeholders you were not meant to keep, such as `<project-abbr>` after the user gave a value.
- Check `git status` to confirm no secret or local settings file is tracked.
