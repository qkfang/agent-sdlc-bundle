#Requires -Version 7.4
# Gives the GitHub service principal Contributor and User Access Administrator on the resource group.
# Without -Environment it is the default environment in .sdlc/config.json.
param([string]$Environment)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot
$config = Get-Content "$root/.sdlc/config.json" -Raw | ConvertFrom-Json
$configName = if ($Environment) { $Environment } else { $config.defaultEnvironment }
$target = $config.environments.$configName
if (-not $target) { throw "Environment '$configName' is not in .sdlc/config.json." }
$name = $target.variables.AZURE_SERVICE_PRINCIPAL ?? $config.variables.AZURE_SERVICE_PRINCIPAL ?? 'sp-github-01'

if ((az group exists --name $target.resourceGroup) -eq 'false') {
    throw "Resource group $($target.resourceGroup) does not exist. Deploy it first with ./deploy/deploy.ps1 and the param file of '$configName'."
}
$scope = az group show --name $target.resourceGroup --query id --output tsv

$ids = @(az ad sp list --display-name $name --query "[?displayName=='$name'].id" --output tsv)
if ($ids.Count -eq 0) { throw "No service principal is named '$name'. Create it with ./script/set-azure-secret.ps1 of the sdlc-az-deploy skill." }
if ($ids.Count -gt 1) { throw "More than one service principal is named '$name'. Set AZURE_SERVICE_PRINCIPAL to a unique name." }
$objectId = $ids[0]

# The portal option "all roles except privileged administrator roles":
# Owner, User Access Administrator and Role Based Access Control Administrator cannot be assigned or removed.
$privileged = '8e3af657-a8ff-443c-a75c-2fe8c4bcb635, 18d7d88d-d35e-4fb5-a5c3-7773c20a72d9, f58310d9-a9f6-439a-9e8d-f62e7b41a168'
$attribute = 'Microsoft.Authorization/roleAssignments:RoleDefinitionId'
# Keep it on one line: on Windows, az is a batch file, which cuts an argument at a line break.
$condition = "((!(ActionMatches{'Microsoft.Authorization/roleAssignments/write'})) OR (@Request[$attribute] ForAnyOfAllValues:GuidNotEquals {$privileged})) AND ((!(ActionMatches{'Microsoft.Authorization/roleAssignments/delete'})) OR (@Resource[$attribute] ForAnyOfAllValues:GuidNotEquals {$privileged}))"

function Get-Assignment([string]$Role) {
    az role assignment list --role $Role --scope $scope --query "[?principalId=='$objectId']" --output json | ConvertFrom-Json
}

$assignee = '--assignee-object-id', $objectId, '--assignee-principal-type', 'ServicePrincipal', '--scope', $scope

if (-not (Get-Assignment 'Contributor')) {
    az role assignment create --role Contributor @assignee --output none
}

$access = Get-Assignment 'User Access Administrator'
if (-not $access) {
    az role assignment create --role 'User Access Administrator' @assignee `
        --condition $condition --condition-version '2.0' --output none
} elseif (("$($access.condition)" -replace '\s') -ne ($condition -replace '\s')) {
    throw "'$name' already has User Access Administrator on $($target.resourceGroup) with no condition or a different one. Kept it. Check it in the portal: resource group > Access control (IAM) > Role assignments."
}

$other = az role assignment list --scope $scope --include-inherited --output json | ConvertFrom-Json |
    Where-Object {
        $_.principalId -eq $objectId -and (
            $_.roleDefinitionName -in 'Owner', 'Role Based Access Control Administrator' -or
            ($_.roleDefinitionName -eq 'User Access Administrator' -and $_.scope -ne $scope))
    }
if ($other) {
    Write-Warning "'$name' also has $($other.roleDefinitionName -join ', '), which the condition does not limit."
}

Write-Host "'$name' roles on $($target.resourceGroup):"
az role assignment list --scope $scope --query "[?principalId=='$objectId'].{Role:roleDefinitionName, Condition:conditionVersion}" --output table
