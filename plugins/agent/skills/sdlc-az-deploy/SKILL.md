---
name: sdlc-az-deploy
description: Set up and test a project's Azure deployment end to end. Deploys the Bicep locally with a script, copies the shared Azure credential from Key Vault (default kv-mcm) to the AZURE_CREDENTIALS GitHub secret, then runs and verifies the GitHub Actions workflows. Use when the user asks to set up, test, verify or fix an Azure deployment, CI/CD or a GitHub Actions deployment.
---

# SDLC Azure deploy

Get the project deployed to Azure twice, first from this machine and then from GitHub Actions, and fix what fails on the way. The work is done only when the workflow runs succeed.

## Requirements

- Azure CLI, signed in with `az login`.
- PowerShell 7.4 or later.
- GitHub CLI, signed in with `gh auth login`. The GitHub MCP server cannot create environments or secrets, or start workflows. If `gh` is missing, ask before installing it (`winget install --id GitHub.cli`); the user signs in.
- An `origin` remote on GitHub. If there is none, use the `gh-repo-init` skill.
- `infra/main.bicepparam` and `.github/workflows/10-infra.yml`. If they are missing, use the `sdlc-init` skill.

## Files

| Template in `resources/` | Copy to | Does |
| --- | --- | --- |
| `deploy.ps1` | `deploy/deploy.ps1` | Deploys a Bicep param file (`-ParameterFile`, by default `infra/main.bicepparam`) and prints its progress; `10-infra` calls it. `main.<env>.bicepparam` deploys to environment `<env>`. Reads `.env` (`.env.<env>` for other environments) for secure parameters |
| `set-azure-secret.ps1` | `script/set-azure-secret.ps1` | Copies the shared credential from Key Vault to the `AZURE_CREDENTIALS` GitHub secret |

## Secure parameters

Values that must not be committed, such as a client ID or the user's object ID, are read in the param file with `readEnvironmentVariable('<NAME>')`.

- Locally they come from `.env`, or `.env.<env>` for another environment. Keep the names, without values, in `.env.template`.
- In GitHub they are secrets of the same name, set from the file without printing it: `gh secret set -f .env`, plus `--env <env>` in `env` mode. The file must hold only deployment values.
- The workflow step that deploys sets each name in its `env`, as `${{ secrets.<NAME> }}`.
- `.gitignore` ignores `.env` and `.env.*`, but not `.env.template`.

## Shared credential

All projects share one credential in Key Vault: the secret `AZURE-CREDENTIALS-<service principal>`, holding the JSON with `clientId`, `clientSecret`, `subscriptionId` and `tenantId`. `set-azure-secret.ps1` reads it and sets the GitHub secret without printing it, so run it yourself. Never create a service principal or a client secret instead.

The script reads these from `environments.<env>.variables`, then `variables`, in `.sdlc/config.json`:

| Variable | Default |
| --- | --- |
| `AZURE_SERVICE_PRINCIPAL` | `sp-github-01` |
| `AZURE_CREDENTIALS_KEYVAULT` | `/subscriptions/ec393ab8-9125-4b62-9772-2588207ebc95/resourceGroups/rg-my-common/providers/Microsoft.KeyVault/vaults/kv-mcm` |

The vault is given by its full resource ID, not its name. No other IDs, and no secrets, go in the config.

| Script error | Fix |
| --- | --- |
| `full resource ID` | Set the ID from `az keyvault show --name <vault> --query id --output tsv` |
| `ForbiddenByRbac` | `az login` needs `Key Vault Secrets User` on the vault; `Owner` alone cannot read secrets. Ask before assigning the role |
| `SecretNotFound` or `needs JSON with` | Ask the user to fix the secret in the vault, then run the script again |

## Rules

- Never overwrite an existing file. If `deploy/deploy.ps1` exists, use it. If it lacks `-WhatIf` or `.env` loading that the project needs, ask to update it from the template.
- A Bicep deployment must show progress while it runs, locally and in GitHub Actions. If an existing `deploy/deploy.ps1` is silent, ask to update it from the template.
- If an existing `script/set-azure-secret.ps1` differs from the template, show the difference and ask to update it.
- Never ask the user to paste a secret into the chat, and never print one or write it to a file.
- Ask before the first Azure deployment (show the subscription and resource group, as resources are billed), and before committing and pushing.
- Do not delete Azure resources, app registrations or role assignments.

## Steps

### 1. Prepare

1. Use the `sdlc-config` skill to check that `environmentMode` and `project.abbr` are set, and `environments.<env>.location` if the resource group does not exist. Add `AZURE_SERVICE_PRINCIPAL` and `AZURE_CREDENTIALS_KEYVAULT`.
2. Copy the files in the table.

### 2. Deploy locally

1. Show `az account show` and the resource group, and ask the user to confirm.
2. If the param file uses `readEnvironmentVariable`, check that `.env` has each name. Ask the user to fill in missing values in the file, not in the chat.
3. Run `./deploy/deploy.ps1 -WhatIf`, and report any deletion or unexpected change before going on.
4. Run `./deploy/deploy.ps1`, then each app's `./deploy/deploy-<app-name>.ps1`, which waits for `/health`. `deploy.ps1` prints each resource's state, checking every 10 seconds. Do not hide that output, and tell the user the progress while it runs.
5. Check that `az deployment group list --resource-group <rg> -o table` shows `Succeeded`.

Fix errors and rerun. Do not continue until the local deployment works.

For another environment (`env` mode only), pass `-ParameterFile infra/main.<env>.bicepparam` to the deployment scripts, and `-Environment <env>` to `set-azure-secret.ps1` below.

### 3. Set up GitHub

1. Run `./script/set-azure-secret.ps1`. In `single` mode it sets a repository secret. In `env` mode it creates the GitHub environment `-Environment` (default `defaultEnvironment`) and sets its secret, or a repository secret where environments are not available. Then set the secure parameters, if any, as in Secure parameters.
2. Check `gh secret list` (with `--env <env>` in `env` mode). The value cannot be read back, so the workflow run is the real test.
3. The script assigns no roles, and a new resource group has none for the service principal. Unless it already has them, or if the Bicep assigns roles (`Microsoft.Authorization/roleAssignments`), use the `sdlc-az-rbac` skill now, before running the workflows. Its script keeps existing roles.

### 4. Check the workflows

For each `.github/workflows/*.yml` that deploys:

- It has `workflow_dispatch`. In `single` mode, no job has `environment`. In `env` mode, every job has `environment: <env>`, including the default environment's.
- A job passes `infra/main.bicepparam` to the script for the default environment, and `infra/main.<env>.bicepparam` for another.
- It signs in with `azure/login@v3` and `creds: ${{ secrets.AZURE_CREDENTIALS }}`.
- The script it runs exists, and `on.push.paths` covers the script, what it deploys (the Bicep, or the app's `src/` and test folders) and `.sdlc/config.json`.
- The step that runs `deploy.ps1` sets each `readEnvironmentVariable` name of the param file in its `env`.
- The files it needs are tracked by Git, such as `.sdlc/config.json` and `package-lock.json`. The runner is Linux, so the case of file names must match.

### 5. Run the workflows

1. Show the changes, ask the user, then commit and push. A workflow can only be started once its file is on the default branch.
2. Take the workflows in number order, `10-infra` first, and finish one before the next:
   - If the push already started a run, watch that one. Starting another would cancel it.
   - Otherwise, run `gh workflow run <file> --ref <branch>`.

   ```pwsh
   gh run list --workflow <file> --limit 3 --json databaseId,event,headSha,status,conclusion,url
   gh run watch <run-id> --exit-status
   gh run view <run-id> --log-failed
   ```

3. If a run fails, find the cause in the log, fix it, and run again. If it needs rights or a value only the user has, say which.

| Error | Likely cause |
| --- | --- |
| Login fails with `Not all values are present` | No `AZURE_CREDENTIALS` secret; run `./script/set-azure-secret.ps1` |
| Login fails with `AADSTS700016` or `AADSTS7000215` | The credential in Key Vault is wrong or expired; fix it there and run `./script/set-azure-secret.ps1` again |
| `No subscriptions found` or `AuthorizationFailed` | Service principal lacks Contributor on the resource group; a new role can take a few minutes |
| `AuthorizationFailed` on `Microsoft.Authorization/roleAssignments/write` | The Bicep assigns roles; use the `sdlc-az-rbac` skill |
| `MissingSubscriptionRegistration` | Run the local deployment, or `az provider register --namespace <namespace>` |
| `ResourceNotFound` for a web app | `10-infra` has not finished or failed, or `$webAppName` in the app script does not match the Bicep |
| `Website with given name ... already exists` | Web app names are global; ask for another `project.abbr` or app name |
| `/health is not healthy` | The app fails to start; read `az webapp log tail --resource-group <rg> --name <web-app>` |

### 6. Report

Give the result of the local deployment, the GitHub secret and any environment, each workflow run with its URL, and each app URL. Say plainly if anything is not yet verified.
