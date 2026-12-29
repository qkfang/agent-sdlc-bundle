#Requires -Version 7.4
# Puts real service principal credentials in the AZURE_CREDENTIALS secret. The client secret is never printed or saved.
# environmentMode in .sdlc/config.json: 'single' sets the repository secret; 'env' sets the secret of the GitHub
# environment -Environment (default: defaultEnvironment), which is created if missing.
# With -KeyVault or AZURE_CREDENTIALS_KEYVAULT, it copies the Key Vault secret AZURE-CREDENTIALS-<service principal>.
param([string]$Environment, [string]$KeyVault)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot
$config = Get-Content "$root/.sdlc/config.json" -Raw | ConvertFrom-Json
$configName = if ($Environment) { $Environment } else { $config.defaultEnvironment }
$target = $config.environments.$configName
if (-not $target) { throw "Environment '$configName' is not in .sdlc/config.json." }
if ($config.environmentMode -eq 'single' -and $configName -ne $config.defaultEnvironment) {
    throw "environmentMode in .sdlc/config.json is 'single'. Set it to 'env' to use environment '$configName'."
}
# Without environmentMode, -Environment decides.
$githubEnvironment = if ($config.environmentMode -eq 'env') { $configName } elseif (-not $config.environmentMode) { $Environment }
$name = $target.variables.AZURE_SERVICE_PRINCIPAL ?? $config.variables.AZURE_SERVICE_PRINCIPAL ?? 'sp-github-01'
if (-not $KeyVault) { $KeyVault = $target.variables.AZURE_CREDENTIALS_KEYVAULT ?? $config.variables.AZURE_CREDENTIALS_KEYVAULT }

Push-Location $root
try {
    # Check GitHub access before creating any credential.
    $repo = gh repo view --json nameWithOwner --jq .nameWithOwner
    $hasEnvironment = $false
    if ($githubEnvironment) {
        try {
            $hasEnvironment = $githubEnvironment -in @(gh api "repos/$repo/environments" --paginate --jq '.environments[].name')
            if (-not $hasEnvironment) {
                gh api --method PUT "repos/$repo/environments/$githubEnvironment" --silent
                $hasEnvironment = $true
            }
        } catch {
            Write-Warning "Could not create environment '$githubEnvironment', so a repository secret is used."
        }
    }
    $secretScope = @(if ($hasEnvironment) { '--env', $githubEnvironment })

    if ($KeyVault) {
        $secretName = "AZURE-CREDENTIALS-$name"
        $value = az keyvault secret show --vault-name $KeyVault --name $secretName --query value --output tsv | Out-String
        # A parse error can quote the secret, so it is not shown.
        try { $credentials = $value | ConvertFrom-Json } catch { $credentials = $null }
        $missing = @('clientId', 'clientSecret', 'subscriptionId', 'tenantId' |
            Where-Object { $credentials.$_ -in $null, '', 'dummy' })
        if ($missing) { throw "Secret '$secretName' in Key Vault '$KeyVault' needs JSON with $($missing -join ', ')." }
        if ($credentials.subscriptionId -ne (az account show --query id --output tsv)) {
            Write-Warning "Secret '$secretName' signs in to a different subscription than 'az account show'."
        }
        $credentials | ConvertTo-Json -Compress | gh secret set AZURE_CREDENTIALS @secretScope
        Write-Host "AZURE_CREDENTIALS now holds '$secretName' from Key Vault '$KeyVault'."
        return
    }

    if ((az group exists --name $target.resourceGroup) -eq 'false') {
        throw "Resource group $($target.resourceGroup) does not exist. Deploy it first with ./deploy/deploy.ps1 and the param file of '$configName'."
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
            --display-name "$($config.project.name)-$configName" --query password --output tsv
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
