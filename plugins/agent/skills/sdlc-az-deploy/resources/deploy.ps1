#Requires -Version 7.4
[CmdletBinding()]
param(
    [string]$ParameterFile = 'infra/main.bicepparam',
    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot
$config = Get-Content "$root/.sdlc/config.json" -Raw | ConvertFrom-Json
# main.<env>.bicepparam deploys to <env>, main.bicepparam to the default environment.
$Environment = if ((Split-Path $ParameterFile -Leaf) -match '^main\.(.+)\.bicepparam$') { $Matches[1] } else { $config.defaultEnvironment }
$target = $config.environments.$Environment
if (-not $target) { throw "Environment '$Environment' is not in .sdlc/config.json." }

$group = $target.resourceGroup
if ((az group exists --name $group) -eq 'false') {
    if ($WhatIf) {
        Write-Host "Resource group $group does not exist, so everything would be created."
        return
    }
    if (-not $target.location) { throw "Set environments.$Environment.location in .sdlc/config.json." }
    az group create --name $group --location $target.location --output none
}

# Local values of the secure parameters. The workflow sets them from GitHub secrets instead.
$envFile = if ($Environment -eq $config.defaultEnvironment) { "$root/.env" } else { "$root/.env.$Environment" }
$loaded = @()
if (Test-Path $envFile) {
    foreach ($line in Get-Content $envFile) {
        if ($line -match '^\s*(\w+)\s*=\s*(.*?)\s*$' -and -not [Environment]::GetEnvironmentVariable($Matches[1])) {
            [Environment]::SetEnvironmentVariable($Matches[1], ($Matches[2] -replace '^([''"])(.*)\1$', '$2'))
            $loaded += $Matches[1]
        }
    }
}
$parameters = [IO.Path]::Combine($root, $ParameterFile)

$timer = [Diagnostics.Stopwatch]::StartNew()
$states = @{}

function Write-Step([string]$Text) {
    Write-Host "[$($timer.Elapsed.ToString('hh\:mm\:ss'))] $Text"
}

# Prints each resource that changed state, including those inside Bicep modules.
function Show-Operations([string]$ResourceGroup, [string]$Deployment) {
    $operations = az deployment operation group list --resource-group $ResourceGroup --name $Deployment --output json |
        ConvertFrom-Json
    foreach ($operation in $operations.properties) {
        if ($operation.provisioningOperation -ne 'Create') { continue }
        $resource = $operation.targetResource
        if ($resource.resourceType -eq 'Microsoft.Resources/deployments' -and $resource.id -like '*/resourceGroups/*') {
            Show-Operations ($resource.id -split '/')[4] $resource.resourceName
        }
        if ($states[$resource.id] -ne $operation.provisioningState) {
            $states[$resource.id] = $operation.provisioningState
            $script:changed = $true
            Write-Step "$($operation.provisioningState) $($resource.resourceType) $($resource.resourceName)"
        }
    }
}

Write-Step "$($WhatIf ? 'Previewing' : 'Deploying') $ParameterFile to $group"
try {
    if ($WhatIf) {
        az deployment group what-if --resource-group $group --parameters $parameters
        return
    }
    az deployment group create `
        --resource-group $group `
        --name main `
        --parameters $parameters `
        --no-wait `
        --output none
} finally {
    # So that a later run in this shell, for another environment, does not reuse them.
    foreach ($name in $loaded) { [Environment]::SetEnvironmentVariable($name, $null) }
}

do {
    Start-Sleep -Seconds 10
    $state = az deployment group show --resource-group $group --name main --query properties.provisioningState --output tsv
    $script:changed = $false
    Show-Operations $group main
    if (-not $script:changed) { Write-Step "Deployment $state" }
} until ($state -in 'Succeeded', 'Failed', 'Canceled')

if ($state -ne 'Succeeded') {
    az deployment group show --resource-group $group --name main --query properties.error
    throw "Deployment of $ParameterFile to $group ended as $state."
}

Write-Step "Deployed $ParameterFile to $group"
