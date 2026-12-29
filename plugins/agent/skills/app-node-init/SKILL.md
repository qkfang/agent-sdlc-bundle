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
| `app/server.js` | `src/<app-name>/server.js` |
| `deploy-app.ps1` | `deploy/deploy-<app-name>.ps1` |
| `app-deploy.yml` | `.github/workflows/<seq>-<app-name>.yml` |

The Bicep is not in this table, because it is merged into the project's own. See Infrastructure.

## Infrastructure

Integrate the app into the project's existing Bicep. Do not create a separate `infra/<app-name>.bicep`. `resources/app.bicep` and `resources/modules/web-app.bicep` show the resources and settings the app needs, and the structure to use.

1. Find the entry point that `deploy/deploy.ps1` deploys, usually `infra/main.bicep` with `infra/main.bicepparam`. Read it and its modules, and follow their naming, parameters, tags and layout. If `infra/` has no Bicep, first copy `main.bicep` and `main.bicepparam` from the `sdlc-init` skill's `resources/`.
2. Parameters: reuse the ones for the project code, `env` and region. Add `skuName` only if you declare the plan. If there is no `env` parameter, add it as in the `sdlc-init` skill's `main.bicep`.
3. Plan: reuse a Linux App Service plan if there is one, and set `alwaysOn` from its SKU. Otherwise declare `asp-<project-abbr>` once, to be shared by the project's web apps.
4. Module: reuse a web app module if there is one, adding only the parameters this app needs, with defaults that leave existing apps unchanged. Otherwise copy `resources/modules/web-app.bicep` to `infra/modules/web-app.bicep`.
5. Add one `module` block for the app, as in `resources/app.bicep`, with the web app name `web-<project-abbr>-<app-name>`. New names end with `-<env>` when `env` is set. If the project names resources differently, follow it and set `$webAppName` in the deployment script to match.

## Rules

- Never overwrite an existing file. If `src/<app-name>/` already has code, stop and ask for another name.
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
./deploy/deploy.ps1                      # infrastructure, needs az login
./deploy/deploy-<app-name>.ps1           # app code
```

## Checks

- Run the app and request `/health`, if Node.js 24 or later is available.
- Run `az bicep build-params --file infra/main.bicepparam --stdout` (or the project's param file), if the Azure CLI is available.
- Search the new files, except `node_modules/`, for leftover `<app-name>` and `<seq>`.
