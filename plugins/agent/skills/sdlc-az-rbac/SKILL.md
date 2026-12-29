---
name: sdlc-az-rbac
description: Give the GitHub Actions service principal (default sp-github-01) Contributor and User Access Administrator on the project's resource group, without the right to assign privileged roles. Use when the user asks to add RBAC or role assignments for the GitHub service principal, when a deployment fails on Microsoft.Authorization/roleAssignments/write, or asks for sdlc-az-rbac.
---

# SDLC Azure RBAC

Give the service principal that GitHub Actions signs in with these roles on the resource group:

| Role | Lets it |
| --- | --- |
| Contributor | Create and change resources |
| User Access Administrator, with a condition | Assign and remove roles, except Owner, User Access Administrator and Role Based Access Control Administrator |

## Requirements

- PowerShell 7.4 or later, and Azure CLI signed in with `az login`.
- Owner, User Access Administrator or Role Based Access Control Administrator on the resource group.
- The resource group and the service principal exist. To create the resource group, use the `sdlc-az-deploy` skill.

## Script

`resources/set-azure-rbac.ps1` of this skill, copied to `script/set-azure-rbac.ps1`.

| Parameter | When omitted |
| --- | --- |
| `-ResourceGroup` | `environments.<env>.resourceGroup` in `.sdlc/config.json` |
| `-ServicePrincipal` | `AZURE_SERVICE_PRINCIPAL` in `environments.<env>.variables` or `variables`, else `sp-github-01` |
| `-Environment` | `defaultEnvironment` |

Without `.sdlc/config.json`, pass `-ResourceGroup`.

## Rules

- Assign only these two roles, at resource group scope. Never assign them on the subscription.
- Never assign User Access Administrator without the condition.
- Do not delete or change existing role assignments. Never overwrite an existing file.
- Never write subscription IDs, tenant IDs or client IDs to a file.

## Steps

1. Find the resource group and service principal: from the request, else `.sdlc/config.json`, else ask.
2. Copy the script.
3. Show `az account show`, the resource group, the service principal and the two roles, and ask the user to confirm.
4. Run `./script/set-azure-rbac.ps1`, with parameters only for values that differ from the defaults. If it fails with `AuthorizationFailed`, the user lacks the rights above: ask an admin to run the script.
5. Report the roles table and any warning. A new role can take a few minutes to work in a workflow.
