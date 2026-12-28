---
name: app-node-init
description: Create a starter Node.js (Express) web app for Azure App Service in src/<app-name>, with its Bicep, deployment script and GitHub Actions workflow. Use when the user asks to initialize, add, create or scaffold a Node.js, Express or JavaScript web app or API in a project.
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
| `app.bicep` | `infra/<app-name>.bicep` |
| `app.bicepparam` | `infra/<app-name>.bicepparam` |
| `deploy-app.ps1` | `deploy/deploy-<app-name>.ps1` |
| `app-deploy.yml` | `.github/workflows/<seq>-<app-name>.yml` |

The Bicep creates a Linux App Service plan `asp-<project-abbr>`, shared by the project's web apps, and a web app `web-<project-abbr>-<app-name>`.

## Rules

- Never overwrite an existing file. If `src/<app-name>/` already has code, stop and ask for another name.
- If a `*-<app-name>.yml` workflow exists, keep it and do not add another.
- Never write secrets, subscription IDs, tenant IDs or client IDs into tracked files.
- Do not deploy to Azure unless the user asks.

## Steps

1. Collect the inputs.
2. Use the `sdlc-config` skill to make sure `.sdlc/config.json` exists, and add `<app-name>` to `components`.
3. Copy the files in the table, and replace `<app-name>` and `<seq>` in the copies. Leave other placeholders as they are. Remove `src/<app-name>/.gitkeep` if present.
4. Make sure `.gitignore` has `node_modules/`, `publish/` and `.env`.
5. Run `npm install` in `src/<app-name>` to create `package-lock.json`. It is committed, and the deployment needs it.
6. Run the checks below and report the results.
7. Tell the user what deployment needs:
   - `project.abbr` set in `.sdlc/config.json`
   - a GitHub `dev` environment and an `AZURE_CREDENTIALS` secret, for a service principal with Contributor on the resource group
   - `environments.dev.location`, if the resource group does not exist yet (creating it needs subscription-level rights)
   - the default `B1` plan is billed; to change it, set `param skuName` to the same value in every web app's param file

## Run and deploy

```pwsh
npm --prefix src/<app-name> run dev      # http://localhost:3000
./deploy/deploy-<app-name>.ps1           # needs az login
```

## Checks

- Run the app and request `/health`, if Node.js 24 or later is available.
- Run `az bicep build-params --file infra/<app-name>.bicepparam --stdout`, if the Azure CLI is available.
- Search the new files, except `node_modules/`, for leftover `<app-name>` and `<seq>`.
