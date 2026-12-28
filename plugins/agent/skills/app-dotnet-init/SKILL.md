---
name: app-dotnet-init
description: Create a starter .NET web app for Azure App Service in src/<app-name>, with its Bicep, deployment script and GitHub Actions workflow. Use when the user asks to initialize, add, create or scaffold a .NET, ASP.NET Core or C# web app or API in a project.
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
4. Make sure `.gitignore` has `bin/`, `obj/` and `publish/`.
5. Run the checks below and report the results.
6. Tell the user what deployment needs:
   - `project.abbr` set in `.sdlc/config.json`
   - a GitHub `dev` environment and an `AZURE_CREDENTIALS` secret, for a service principal with Contributor on the resource group
   - `environments.dev.location`, if the resource group does not exist yet (creating it needs subscription-level rights)
   - the default `B1` plan is billed; to change it, set `param skuName` to the same value in every web app's param file

## Run and deploy

```pwsh
dotnet run --project src/<app-name>      # http://localhost:5080
./deploy/deploy-<app-name>.ps1           # needs az login
```

## Checks

- Run `dotnet build src/<app-name>`, if the .NET 10 SDK is available.
- Run `az bicep build-params --file infra/<app-name>.bicepparam --stdout`, if the Azure CLI is available.
- Search the new files for leftover `<app-name>` and `<seq>`.
