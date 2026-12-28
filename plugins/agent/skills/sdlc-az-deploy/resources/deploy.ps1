#Requires -Version 7.4
param([string]$Environment)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot
$config = Get-Content "$root/.sdlc/config.json" -Raw | ConvertFrom-Json
if (-not $Environment) { $Environment = $config.defaultEnvironment }
$target = $config.environments.$Environment
if (-not $target) { throw "Environment '$Environment' is not in .sdlc/config.json." }

if ((az group exists --name $target.resourceGroup) -eq 'false') {
    if (-not $target.location) { throw "Set environments.$Environment.location in .sdlc/config.json." }
    az group create --name $target.resourceGroup --location $target.location --output none
}

az deployment group create `
    --resource-group $target.resourceGroup `
    --name main `
    --parameters "$root/infra/main.bicepparam" `
    --output none

Write-Host "Deployed main.bicep to $($target.resourceGroup)"
