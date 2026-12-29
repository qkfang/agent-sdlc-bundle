---
name: app-dotnet-init
description: Create a starter .NET web app for Azure App Service in src/<app-name>, with its resources added to the project's Bicep, a deployment script and a GitHub Actions workflow. Use when the user asks to initialize, add, create or scaffold a .NET, ASP.NET Core or C# web app or API in a project.
---

# .NET app init

Add a minimal ASP.NET Core (.NET 10) web app that can be deployed to App Service. Copy the templates in `resources/` instead of running `dotnet new`.

## Inputs

| Placeholder | Meaning | Value |
| --- | --- | --- |
| `<app-name>` | Folder under `src/`, kebab-case | Ask if not given, for example `web` |
| `<seq>` | Order number of the workflow | Highest number prefix in `.github/workflows/` plus 10, at least `20` |

`10` is left for `10-infra`. With only `10-infra.yml`, the first app gets `20-<app-name>.yml`.

## Files

| Template in `resources/` | Copy to |
| --- | --- |
| `app/app.csproj.template` | `src/<app-name>/<app-name>.csproj` |
| `app/Program.cs` | `src/<app-name>/Program.cs` |
| `app/appsettings.json` | `src/<app-name>/appsettings.json` |
| `app/Properties/launchSettings.json` | `src/<app-name>/Properties/launchSettings.json` |
| `test/app.Tests.csproj.template` | `test/<app-name>.Tests/<app-name>.Tests.csproj` |
| `test/HealthTests.cs` | `test/<app-name>.Tests/HealthTests.cs` |
| `deploy-app.ps1` | `deploy/deploy-<app-name>.ps1` |
| `app-deploy.yml` | `.github/workflows/<seq>-<app-name>.yml` |

The Bicep is not in this table, because it is merged into the project's own. See Infrastructure.

## Infrastructure

Integrate the app into the project's existing Bicep. Do not create a separate `infra/<app-name>.bicep`. `resources/app.bicep` and `resources/modules/web-app.bicep` show the resources and settings the app needs, and the structure to use.

1. Find the entry point that `deploy/deploy.ps1` deploys, usually `infra/main.bicep` with `infra/main.bicepparam`. Read it and its modules, and follow their naming, parameters, tags and layout. If `infra/` has no Bicep, first copy `main.bicep` and `main.bicepparam` from the `sdlc-init` skill's `resources/`.
2. Parameters: reuse the ones for the project code, `env` and region. Add `skuName` only if you declare the plan. If there is no `env` parameter, add it as in the `sdlc-init` skill's `main.bicep`.
3. Plan: reuse a Linux App Service plan if there is one, and set `alwaysOn` from its SKU. Otherwise declare `asp-<project-abbr>` once, to be shared by the project's web apps.
4. Module: reuse a web app module if there is one, adding only the parameters this app needs, with defaults that leave existing apps unchanged. Otherwise copy `resources/modules/web-app.bicep` to `infra/modules/web-app.bicep`.
5. Add one `module` block for the app, as in `resources/app.bicep`, with the web app name `web-<project-abbr>` when `<app-name>` is `web`, else `web-<project-abbr>-<app-name>`. New names end with `-<env>` when `env` is set. If the project names resources differently, follow it and set `$webAppName` in the deployment script to match.
6. The module gives the app a system-assigned identity (output `principalId`). Pass non-secret settings in `appSettings`, and the project's Log Analytics workspace ID in `logsWorkspaceId`.

Web app names are global. If the deployment says the name is taken, ask for another abbreviation or app name.

## Rules

- Never overwrite an existing file. If `src/<app-name>/` already has code, stop and ask for another name.
- If the project already has tests, follow their framework and folder instead of the test templates, and point the workflow's `Test` step at them.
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
5. Make sure `.gitignore` has `bin/`, `obj/` and `publish/`.
6. Run the checks below and report the results.
7. Tell the user what deployment needs:
   - `project.abbr` set in `.sdlc/config.json`
   - an `AZURE_CREDENTIALS` secret (repository, or per GitHub environment in `env` mode), for a service principal with Contributor on the resource group
   - `environments.dev.location`, if the resource group does not exist yet (creating it needs subscription-level rights)
   - the infrastructure deployed before the app; on a first push, rerun the app workflow if it ran before `10-infra` finished
   - a new `B1` plan is billed; to change it, set `param skuName` in the Bicep param file

## Run and deploy

```pwsh
dotnet run --project src/<app-name>      # http://localhost:5080
dotnet test test/<app-name>.Tests
./deploy/deploy.ps1                      # infrastructure, needs az login
./deploy/deploy-<app-name>.ps1           # app code, then waits for /health
```

## Checks

- Run `dotnet test test/<app-name>.Tests`, if the .NET 10 SDK is available.
- Run `az bicep build-params --file infra/main.bicepparam --stdout` (or the project's param file), if the Azure CLI is available.
- Search the new files for leftover `<app-name>` and `<seq>`.
