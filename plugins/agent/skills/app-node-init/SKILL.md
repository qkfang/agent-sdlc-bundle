---
name: app-node-init
description: Create a starter Node.js (Express) web app for Azure App Service in src/<app-name>, with its resources added to the project's Bicep, a deployment script and a GitHub Actions workflow. Use when the user asks to initialize, add, create or scaffold a Node.js, Express or JavaScript web app or API in a project.
---

# Node.js app init

Add a minimal Express 5 (Node.js 24 LTS) web app that can be deployed to App Service. Copy the templates in `resources/` instead of using a generator.

## Inputs

| Placeholder | Meaning | Value |
| --- | --- | --- |
| `<app-name>` | Folder under `src/`, kebab-case | Ask if not given, for example `web` |
| `<seq>` | Order number of the workflow | Highest number prefix in `.github/workflows/` plus 10, at least `20` |

`10` is left for `10-infra`. With only `10-infra.yml`, the first app gets `20-<app-name>.yml`.

## Files

| Template in `resources/` | Copy to |
| --- | --- |
| `app/package.json.template` | `src/<app-name>/package.json` |
| `app/app.js` | `src/<app-name>/app.js` |
| `app/server.js` | `src/<app-name>/server.js` |
| `test/app.test.mjs` | `test/<app-name>.Tests/app.test.mjs` |
| `deploy-app.ps1` | `deploy/deploy-<app-name>.ps1` |
| `app-deploy.yml` | `.github/workflows/<seq>-<app-name>.yml` |

The Bicep is not in this table, because it is merged into the project's own. See Infrastructure.

## Infrastructure

Follow Infrastructure in the `app-dotnet-init` skill (`../app-dotnet-init/SKILL.md`), with its `resources/app.bicep` and `resources/modules/web-app.bicep`. In the app's `module` block, set `linuxFxVersion: 'NODE|24-lts'`.

## Rules

- Never overwrite an existing file. If `src/<app-name>/` already has code, stop and ask for another name.
- If the project already has tests, follow their framework and folder instead of the test template, and point the workflow's `Test` step at them.
- Edit existing Bicep in place, without changing the resources it already declares.
- If a `*-<app-name>.yml` workflow exists, keep it and do not add another.
- For each `infra/main.<env>.bicepparam`, the app workflow has a job for that environment, as in `10-infra`.
- In `env` mode (`environmentMode` in the config), every job sets `environment`, including `environment: <defaultEnvironment>` for the default.
- Never write secrets, subscription IDs, tenant IDs or client IDs into tracked files.
- Do not deploy to Azure unless the user asks.

## Steps

1. Collect the inputs.
2. Use the `sdlc-config` skill to make sure `.sdlc/config.json` exists, and add `<app-name>` to `components`.
3. Copy the files in the table, and replace `<app-name>` and `<seq>` in the copies. Leave other placeholders as they are. Remove `src/<app-name>/.gitkeep` if present.
4. Add the app to the Bicep, as in Infrastructure. If `deploy/deploy.ps1` or `.github/workflows/10-infra.yml` is missing, copy it from the `resources/` of the `sdlc-az-deploy` skill (`deploy.ps1`) or the `sdlc-init` skill (`10-infra.yml`).
5. Make sure `.gitignore` has `node_modules/`, `publish/` and `.env`.
6. Run `npm install` in `src/<app-name>` to create `package-lock.json`. It is committed, and the deployment needs it.
7. Run the checks below and report the results.
8. Tell the user what deployment needs:
   - `project.abbr` set in `.sdlc/config.json`
   - an `AZURE_CREDENTIALS` secret (repository, or per GitHub environment in `env` mode), for a service principal with Contributor on the resource group
   - `environments.dev.location`, if the resource group does not exist yet (creating it needs subscription-level rights)
   - the infrastructure deployed before the app; on a first push, rerun the app workflow if it ran before `10-infra` finished
   - a new `B1` plan is billed; to change it, set `param skuName` in the Bicep param file

## Run and deploy

```pwsh
npm --prefix src/<app-name> run dev      # http://localhost:3000
npm --prefix src/<app-name> test
./deploy/deploy.ps1                      # infrastructure, needs az login
./deploy/deploy-<app-name>.ps1           # app code, then waits for /health
```

## Checks

- Run `npm --prefix src/<app-name> test`, if Node.js 24 or later is available.
- Run `az bicep build-params --file infra/main.bicepparam --stdout` (or the project's param file), if the Azure CLI is available.
- Search the new files, except `node_modules/`, for leftover `<app-name>` and `<seq>`.
