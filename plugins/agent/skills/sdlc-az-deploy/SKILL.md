---
name: sdlc-az-deploy
description: Set up and test a project's Azure deployment end to end. Deploys the Bicep locally with a script, creates the AZURE_CREDENTIALS GitHub secret for a service principal (default sp-github-01), then runs and verifies the GitHub Actions workflows. Use when the user asks to set up, test, verify or fix an Azure deployment, CI/CD or a GitHub Actions deployment.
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
| `deploy.ps1` | `deploy/deploy.ps1` | Deploys a Bicep param file (`-ParameterFile`, by default `infra/main.bicepparam`) and prints its progress; `10-infra` calls it. `main.<env>.bicepparam` deploys to environment `<env>` |
| `setup-github.ps1` | `script/setup-github.ps1` | Creates a dummy secret; with `-Environment`, also that GitHub environment |
| `set-azure-secret.ps1` | `script/set-azure-secret.ps1` | Creates or reuses the service principal, and stores the real secret |

## Service principal

Its name is in `.sdlc/config.json`. If the key is missing, add it with the default, `sp-github-01`:

```json
"variables": { "AZURE_SERVICE_PRINCIPAL": "sp-github-01" }
```

`environments.<env>.variables.AZURE_SERVICE_PRINCIPAL` overrides it for one environment. Only the name goes in the config, never IDs or secrets.

## Rules

- Never overwrite an existing file. If `deploy/deploy.ps1` exists, use it.
- A Bicep deployment must show progress while it runs, locally and in GitHub Actions. If an existing `deploy/deploy.ps1` is silent, ask to update it from the template.
- Never ask the user to paste a secret into the chat, and never print one or write it to a file.
- Never overwrite an existing `AZURE_CREDENTIALS` secret with the dummy value.
- Ask before the first Azure deployment (show the subscription and resource group, as resources are billed), and before committing and pushing.
- Do not delete Azure resources, app registrations or role assignments.

## Steps

### 1. Prepare

1. Use the `sdlc-config` skill to check that `project.abbr` is set, and `environments.<env>.location` if the resource group does not exist. Add `AZURE_SERVICE_PRINCIPAL`.
2. Copy the files in the table.

### 2. Deploy locally

1. Show `az account show` and the resource group, and ask the user to confirm.
2. If the resource group exists, run `az deployment group what-if --resource-group <rg> --parameters infra/main.bicepparam`, and report any deletion or unexpected change before going on.
3. Run `./deploy/deploy.ps1`, then each app's `./deploy/deploy-<app-name>.ps1`. `deploy.ps1` prints each resource's state, checking every 10 seconds. Do not hide that output, and tell the user the progress while it runs.
4. Check that `az deployment group list --resource-group <rg> -o table` shows `Succeeded`, and that `/health` of each web app returns 200.

Fix errors and rerun. Do not continue until the local deployment works.

For another environment, use `infra/main.<env>.bicepparam` in `what-if`, pass `-ParameterFile` with it to the deployment scripts, and pass `-Environment <env>` to the setup scripts below.

### 3. Set up GitHub

1. Run `./script/setup-github.ps1`. If there is no `AZURE_CREDENTIALS`, it sets a dummy repository secret. With `-Environment <env>`, it creates that GitHub environment and sets its secret; where environments are not available, it uses a repository secret.
2. Ask the user to set the real value in their own terminal, then wait for the answer:
   - `./script/set-azure-secret.ps1`, which needs the right to register apps and to assign roles on the resource group, or
   - if an admin manages the service principal, `gh secret set AZURE_CREDENTIALS` and paste, at the prompt, the JSON with `clientId`, `clientSecret`, `subscriptionId` and `tenantId`. Add `--env <env>` for an environment secret. The admin also grants Contributor on the resource group.
3. Check `gh secret list` (with `--env <env>` for an environment secret). The value cannot be read back, so the workflow run is the real test.
4. If the Bicep assigns roles (`Microsoft.Authorization/roleAssignments`), Contributor is not enough: use the `sdlc-az-rbac` skill before running the workflows.

### 4. Check the workflows

For each `.github/workflows/*.yml` that deploys:

- It has `workflow_dispatch`. A job for the default environment has no `environment` and passes `infra/main.bicepparam` to the script. A job for another environment has `environment: <env>` and passes `infra/main.<env>.bicepparam`.
- It signs in with `azure/login@v3` and `creds: ${{ secrets.AZURE_CREDENTIALS }}`.
- The script it runs exists, and `on.push.paths` covers the script, what it deploys (the Bicep, or the app's `src/` folder) and `.sdlc/config.json`.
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
| Login fails with `dummy`, `AADSTS700016` or `AADSTS7000215` | Secret is the dummy value, wrong or expired |
| `No subscriptions found` or `AuthorizationFailed` | Service principal lacks Contributor on the resource group; a new role can take a few minutes |
| `AuthorizationFailed` on `Microsoft.Authorization/roleAssignments/write` | The Bicep assigns roles; use the `sdlc-az-rbac` skill |
| `MissingSubscriptionRegistration` | Run the local deployment, or `az provider register --namespace <namespace>` |
| `ResourceNotFound` for a web app | `10-infra` has not finished or failed, or `$webAppName` in the app script does not match the Bicep |

### 6. Report

Give the result of the local deployment, the GitHub secret and any environment, each workflow run with its URL, and each app URL. Say plainly if anything is not yet verified, for example when the secret is still the dummy value.
