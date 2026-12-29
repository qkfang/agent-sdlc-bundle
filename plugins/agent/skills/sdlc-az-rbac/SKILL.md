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
- The resource group and the service principal exist. If not, use the `sdlc-az-deploy` skill.

## Rules

- Assign only these two roles, at resource group scope. Never assign them on the subscription.
- Never assign User Access Administrator without the condition.
- Do not delete or change existing role assignments. Never overwrite an existing file.
- Never write subscription IDs, tenant IDs or client IDs to a file.

## Steps

1. Use the `sdlc-config` skill to check `.sdlc/config.json`. The service principal name is `variables.AZURE_SERVICE_PRINCIPAL`; `environments.<env>.variables` overrides it. If it is missing, add `sp-github-01`.
2. Copy `resources/set-azure-rbac.ps1` from this skill's folder to `script/set-azure-rbac.ps1`.
3. Show `az account show`, the resource group, the service principal and the two roles, and ask the user to confirm.
4. Run `./script/set-azure-rbac.ps1`, with `-Environment <env>` for another environment. If it fails with `AuthorizationFailed`, the user lacks the rights above: ask an admin to run the script.
5. Report the roles table and any warning. A new role can take a few minutes to work in a workflow.
