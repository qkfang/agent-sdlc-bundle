---
name: sdlc-config
description: Create or update the repository configuration file .sdlc/config.json, which holds the project name, abbreviation, description, components, environment mode, resource groups, regions and variables. Use when the user asks to set up, show or change project settings, environment variables or configuration, such as the resource group name or project abbreviation, or when sdlc-init needs these values.
---

# SDLC config

Keep the project's settings in one file, `.sdlc/config.json`, so scripts, Bicep and agents read the same values. Like azd's `.azure/`, it is a hidden folder in the repository root. Unlike `.azure/`, it is committed to Git, so it must not hold secrets.

```
.sdlc/
  config.json          the values
  config.schema.json   allowed keys, used by VS Code for completion and validation
```

## Values

| Key | Meaning | When unknown |
| --- | --- | --- |
| `project.name` | Project name, kebab-case | Use the repository name from `origin`, or the folder name |
| `project.abbr` | Short code used in resource names | Ask; keep `<project-abbr>` until the user gives one |
| `project.description` | One sentence on what the project does | Take it from `README.md`, or ask; keep `<description>` |
| `components` | Folder names under `src/` | `[]` |
| `environmentMode` | `single`: no GitHub environments, repository secrets. `env`: a GitHub environment and secrets per environment, including the default | `env` if workflows set `environment` or `environments` has more than one key, else `single` |
| `defaultEnvironment` | Environment used when none is named | `dev` |
| `environments.<env>.resourceGroup` | Resource group of that environment | `rg-<project-name>` for `dev`; suggest `rg-<project-name>-<env>` for others |
| `environments.<env>.location` | Azure region | Leave `""` |
| `environments.<env>.variables` | Settings that differ per environment | `{}` |
| `variables` | Settings shared by all environments | `{}` |
| `variables.AZURE_SERVICE_PRINCIPAL` | Name of the service principal GitHub Actions signs in with | `sp-github-01` |
| `variables.AZURE_CREDENTIALS_KEYVAULT` | Full resource ID, not the name, of the Key Vault holding its credentials, see `sdlc-az-deploy` | `/subscriptions/ec393ab8-9125-4b62-9772-2588207ebc95/resourceGroups/rg-my-common/providers/Microsoft.KeyVault/vaults/kv-mcm` |

## Rules

- Never invent `project.abbr`.
- Resource group names use the full `project.name`, never `project.abbr`.
- Never write secrets, connection strings, subscription IDs, tenant IDs or client IDs into `.sdlc/`. Put them in GitHub secrets, Key Vault, or an untracked `.env` file. The one exception is the subscription ID in `AZURE_CREDENTIALS_KEYVAULT`.
- Do not add new top-level keys. Custom settings go in `variables`, named in `UPPER_SNAKE_CASE`.
- Change only what the user asked for, and keep the other values.

## Steps

1. If `.sdlc/config.json` exists, read it. Add any missing required keys, then go to step 4.
2. Gather values from the request and the repository: `README.md`, the folders under `src/`, `infra/*.bicepparam`, and `AZURE_LOCATION` and `AZURE_RESOURCE_GROUP` in `.azure/<env>/.env`. Copy no other values from `.azure/`.
3. Copy `resources/config.json` and `resources/config.schema.json` from this skill's folder to `.sdlc/`, and fill in the values you have.
4. Ask the user once for the values you still need, then update `.sdlc/config.json`. When the user gives `project.abbr`, replace `<project-abbr>` everywhere in the file.
5. If other files hardcode a value that the config holds, list them and offer to make them read it. For a Bicep param file:

   ```bicep
   var config = loadJsonContent('../.sdlc/config.json')

   param projectAbbr = config.project.abbr
   ```

   If a workflow deploys from that file, add `.sdlc/config.json` to its `paths`. If a hardcoded value differs from the config, ask which one is right.
6. If `docs/sdlc/rules.md` exists and does not mention `.sdlc/config.json`, add a rule to read project settings from it.

Changing `project.abbr` or a resource group after a deployment creates new resources instead of renaming the old ones. Tell the user before you change either.

## Reading values

```pwsh
$config = Get-Content .sdlc/config.json -Raw | ConvertFrom-Json
$environment = $config.environments.($config.defaultEnvironment)
$environment.resourceGroup
```

## Checks

- Run `Get-Content .sdlc/config.json -Raw | Test-Json -SchemaFile .sdlc/config.schema.json` in PowerShell 7.
- Check that `defaultEnvironment` is a key in `environments`, and the only key in `single` mode.
- Check that `git check-ignore .sdlc/config.json` prints nothing.
- Report the values that are set and the placeholders that are still open.
