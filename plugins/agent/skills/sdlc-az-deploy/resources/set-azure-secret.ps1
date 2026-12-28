#Requires -Version 7.4
# Puts real service principal credentials in the AZURE_CREDENTIALS secret. The client secret is never printed or saved.
param([string]$Environment)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot
$config = Get-Content "$root/.sdlc/config.json" -Raw | ConvertFrom-Json
if (-not $Environment) { $Environment = $config.defaultEnvironment }
$target = $config.environments.$Environment
if (-not $target) { throw "Environment '$Environment' is not in .sdlc/config.json." }
$name = $target.variables.AZURE_SERVICE_PRINCIPAL ?? $config.variables.AZURE_SERVICE_PRINCIPAL ?? 'sp-github-01'

Push-Location $root
try {
    # Check GitHub access before creating any credential.
    $repo = gh repo view --json nameWithOwner --jq .nameWithOwner
    $environments = @()
    try { $environments = @(gh api "repos/$repo/environments" --paginate --jq '.environments[].name') } catch {}
    $secretScope = @(if ($Environment -in $environments) { '--env', $Environment })

    if ((az group exists --name $target.resourceGroup) -eq 'false') {
        throw "Resource group $($target.resourceGroup) does not exist. Run ./deploy/deploy.ps1 first."
    }
    $scope = az group show --name $target.resourceGroup --query id --output tsv
    $account = az account show --output json | ConvertFrom-Json

    $apps = @(az ad app list --display-name $name --query "[?displayName=='$name'].appId" --output tsv)
    if ($apps.Count -gt 1) { throw "More than one app registration is named '$name'. Set AZURE_SERVICE_PRINCIPAL to a unique name." }

    if ($apps.Count -eq 0) {
        $sp = az ad sp create-for-rbac --name $name --role Contributor --scopes $scope --output json | ConvertFrom-Json
        $clientId = $sp.appId
        $clientSecret = $sp.password
    } else {
        $clientId = $apps[0]
        $objectId = az ad sp list --filter "appId eq '$clientId'" --query '[0].id' --output tsv
        if (-not $objectId) { $objectId = az ad sp create --id $clientId --query id --output tsv }
        # Filtering on principalId avoids the directory lookup of --assignee, which fails for a new principal.
        if (-not (az role assignment list --role Contributor --scope $scope --query "[?principalId=='$objectId'].id" --output tsv)) {
            az role assignment create --assignee-object-id $objectId --assignee-principal-type ServicePrincipal `
                --role Contributor --scope $scope --output none
        }
        # Without --append, the reset deletes the secrets that other repositories use.
        $clientSecret = az ad app credential reset --id $clientId --append `
            --display-name "$($config.project.name)-$Environment" --query password --output tsv
    }

    [ordered]@{
        clientId       = $clientId
        clientSecret   = $clientSecret
        subscriptionId = $account.id
        tenantId       = $account.tenantId
    } | ConvertTo-Json -Compress | gh secret set AZURE_CREDENTIALS @secretScope

    Write-Host "AZURE_CREDENTIALS now uses '$name', Contributor on $($target.resourceGroup)."
} finally {
    Pop-Location
}
