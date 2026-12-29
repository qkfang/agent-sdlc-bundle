---
name: iac-bicep
description: Organise and consolidate a project's infrastructure as code into infra/main.bicep, Bicep param files and infra/modules/, with one deployment script and one GitHub Actions workflow. Use when the user asks to consolidate, organise, clean up or modularise Bicep, infrastructure scripts or infrastructure workflows, or to add Azure infrastructure such as networking, storage, Cosmos DB, logging or a VM.
---

# IaC Bicep

Keep all of a project's infrastructure in one place: one entry point, values in param files, one script and one workflow.

## Layout

```
infra/
  main.bicep                    parameters and module blocks
  main.bicepparam               the values, for the default environment
  main.<env>.bicepparam         one per extra environment, only if needed
  modules/<name>.bicep          one per concern
deploy/deploy.ps1               the only infrastructure deployment script
.github/workflows/10-infra.yml  the only infrastructure workflow
```

## Modules

Add only the modules the project needs. Prefer the project's own Bicep over a template.

| Copy to `infra/modules/` | Template | Deploys |
| --- | --- | --- |
| `log.bicep` | `resources/modules/log.bicep` | Log Analytics workspace |
| `network.bicep` | `resources/modules/network.bicep` | Virtual network and network security group |
| `storage.bicep` | `resources/modules/storage.bicep` | Storage account and blob containers, Entra ID access only; `appPrincipalId` gives the app blob access |
| `cosmos.bicep` | `resources/modules/cosmos.bicep` | Serverless Cosmos DB for NoSQL, Entra ID access only, 7-day point-in-time restore; `dataContributorIds` gives data access |
| `web-app.bicep` | `resources/modules/web-app.bicep` of `app-dotnet-init` | Linux web app with managed identity and app logs; the plan is declared as in that skill's `resources/app.bicep` |
| `vm.bicep` | `resources/modules/vm.bicep` | Ubuntu VM with SSH key sign-in and no public IP; needs the network |

Give any other service its own module, such as `key-vault.bicep` or `sql.bicep`.

`resources/main.bicep` and `resources/main.bicepparam` show how to wire the modules. Keep only the blocks and parameters the project needs.

To connect a web app to Cosmos DB, set its app setting `COSMOS_ENDPOINT` to `https://cosmos-<project-abbr>.documents.azure.com:443/` (with the env suffix) and pass its `principalId` output to `dataContributorIds`. Using `cosmos.outputs.endpoint` for the setting would make a cycle. Azure role assignments, as for blob access, need the `sdlc-az-rbac` roles; Cosmos DB data roles do not.

## Param files

- Every value that someone may change is a parameter in `main.bicep` with its value in the `.bicepparam` file.
- No `--parameters name=value` in scripts or workflows, and no JSON parameter files.
- Project settings come from `.sdlc/config.json` with `loadJsonContent`. Do not repeat them as literals.
- Secrets are `@secure()` parameters, read with `readEnvironmentVariable('NAME')` without a default. Locally `NAME` comes from `.env`, and in the workflow from a GitHub secret in `env`, as in the `sdlc-az-deploy` skill.

## Environments and resource names

- Names are `<type>-<project-abbr>`, ending with `-<env>` when the param file sets `env`. Storage accounts take no hyphens. The resource group is the exception: `rg-<project-name>`, set in `.sdlc/config.json`.
- `infra/main.bicepparam` is the default and does not set `env`. It deploys to `defaultEnvironment` of `.sdlc/config.json`.
- `infra/main.<env>.bicepparam` sets `param env = '<env>'` and deploys to `environments.<env>`.
- Scripts and workflows take the param file, not an environment name.
- `environmentMode` in the config: in `single`, no job sets a GitHub `environment`; in `env`, every job does, including `environment: <defaultEnvironment>` for the default.

To add an environment, such as `test`, only when the user needs it:

1. In `.sdlc/config.json`, set `environmentMode` to `env` and add `environments.test`, with `resourceGroup` and `location`. If the mode was `single`, add `environment: <defaultEnvironment>` to the existing deployment jobs.
2. Copy `infra/main.bicepparam` to `infra/main.test.bicepparam`, add `param env = 'test'` and change the values that differ.
3. In each deployment workflow, copy the `deploy` job as `deploy-test`, add `environment: test` and pass `-ParameterFile infra/main.test.bicepparam`. Move it to its own workflow if it should not run on every push.
4. Use the `sdlc-az-deploy` skill to deploy it and set up its GitHub environment.

## Script and workflow

- `deploy/deploy.ps1` comes from `resources/deploy.ps1` of the `sdlc-az-deploy` skill. It takes `-ParameterFile`, by default `infra/main.bicepparam`.
- `.github/workflows/10-infra.yml` comes from `resources/10-infra.yml` of the `sdlc-init` skill. It runs `./deploy/deploy.ps1 -ParameterFile infra/main.bicepparam`.
- If a script or workflow already exists, edit it to match instead of adding another.
- Move other steps of the old scripts, such as role setup or data seeding, into `deploy/`. Never drop them.

## Rules

- Consolidating must not change what is deployed. Keep resource names, types, API versions, SKUs, properties, tags, conditions and resource groups. If existing names include the environment, set `env` in the param file so that they stay the same.
- Inside a module, `deployment().name` changes. Keep the inputs of `uniqueString()` and `guid()` so that names stay the same.
- Keep the deployment scope. For resources in another resource group, set `scope` on the module. If the files mix subscription and resource group scope, ask.
- Ask before moving or deleting files. Never delete Azure resources.
- If the project has `azure.yaml` (azd), keep the paths azd expects, and ask before replacing its deployment.
- Never write secrets, subscription IDs, tenant IDs or client IDs into tracked files.
- Do not deploy to Azure unless the user asks.

## Steps

1. Find all infrastructure code: `*.bicep`, `*.bicepparam`, ARM templates and parameter files, scripts that run `az` or `New-Az*` deployment or create commands, and workflows that run those commands or `azure/arm-deploy` or `azure/bicep-deploy`.
2. Record the baseline outside the repository: `az bicep build` of each entry point, and, if `az` is signed in and the resource group exists, `az deployment group what-if` with its current parameters.
3. Show a table of each file or command and where it goes, with duplicates and conflicts, and ask the user to confirm.
4. Use the `sdlc-config` skill for `.sdlc/config.json`. Build `infra/main.bicep`, the modules and the param files, using `git mv` for moved files.
5. Update the script and workflow. Make sure `on.push.paths` covers `infra/**`, the script and `.sdlc/config.json`.
6. Run the checks. Then remove the replaced files and update references to them, such as app scripts, workflows, `README.md` and `docs/`.
7. Report the new layout, the removed files, the check results and what was not verified. To deploy and test, use the `sdlc-az-deploy` skill.

## Checks

- Run `az bicep build-params --file <param-file> --stdout` for each param file, and `az bicep lint --file infra/main.bicep`.
- Compare the compiled resources with the baseline. Every resource is still there, with the same name and properties.
- Run `what-if` with the new param file, if step 2 did. Explain any create, delete or property change.
- Search for references to removed files, and for `az deployment` outside `deploy/`.
