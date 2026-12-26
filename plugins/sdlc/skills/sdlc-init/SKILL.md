---
name: sdlc-init
description: Scaffold a new project repository with a standard folder structure (src, infra, deploy, script, spec, GitHub Actions), without any app code. Use when the user asks to initialize, bootstrap, set up, or scaffold a new project or repository.
---

# SDLC init

Create the folder structure of a new repository, where each kind of file has one place. Create folders only: do not write application code, Bicep, scripts, or CI workflows.

## Inputs

Ask the user for anything you cannot infer from the request or the existing repository.

| Placeholder | Meaning | Example |
| --- | --- | --- |
| `<project-name>` | Project name, kebab-case | `my-project` |
| `<project-abbr>` | Short code the user provides, used in resource names | `<project-abbr>` until the user gives one |
| Components | Names of the folders under `src/` | `api`, `web` |

Never invent `<project-abbr>`. Leave the placeholder in place until the user supplies a value.

## Structure

```
<project-name>/
  .github/workflows/      CI workflows
  .vscode/mcp.json        copied from resources/mcp.json
  deploy/                 deployment scripts
  docs/sdlc/rules.md      copied from resources/rules.md
  infra/                  infrastructure as code
  script/                 local helper scripts
  spec/                   data contracts (schemas and examples)
  src/<component>/        one folder per component
  .gitignore
  README.md
```

If the user names no components, create `src/` only.

## Rules

- Never overwrite an existing file. Add what is missing and report what was skipped.
- Put an empty `.gitkeep` in each folder that has no other file, because Git does not track empty folders.
- Never write secrets, subscription IDs, tenant IDs or client IDs into tracked files.
- Do not create application code, dependency manifests, tests, Bicep files, scripts, or workflows.

## Steps

1. Inspect the target folder and collect the inputs above.
2. Create the folders in the structure above.
3. Copy `resources/rules.md` from this skill's folder to `docs/sdlc/rules.md`. Replace `<project-abbr>` if the user gave a value. Do not overwrite an existing file.
4. Copy `resources/mcp.json` from this skill's folder to `.vscode/mcp.json`, as-is. If the file exists, merge the `github` server into it instead of overwriting it.
5. Create `.gitignore` and `README.md` in the repository root.
6. Run the checks below and report the results.

## Content guidance

- `.gitignore`: ignore dependency folders (`node_modules/`, `.venv/`), build output (`dist/`), local settings (`.env`, `.env.*` except `.env.template`), and `.azure/`.
- `README.md`: the project name and purpose, the folder table, and a note that the project rules are in `docs/sdlc/rules.md`.

## Checks

- Check that every folder in the structure exists.
- Search for leftover `<...>` placeholders you were not meant to keep, such as `<project-abbr>` after the user gave a value.
- Check that `.vscode/mcp.json` and `docs/sdlc/rules.md` exist and that the JSON parses.
- Check `git status` to confirm no secret or local settings file is tracked.
