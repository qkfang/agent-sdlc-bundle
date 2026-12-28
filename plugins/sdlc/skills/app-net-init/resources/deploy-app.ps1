#Requires -Version 7.4
param([string]$Environment)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$appName = '<app-name>'
$root = Split-Path $PSScriptRoot
$config = Get-Content "$root/.sdlc/config.json" -Raw | ConvertFrom-Json
if (-not $Environment) { $Environment = $config.defaultEnvironment }
$target = $config.environments.$Environment
if (-not $target) { throw "Environment '$Environment' is not in .sdlc/config.json." }

if ((az group exists --name $target.resourceGroup) -eq 'false') {
    if (-not $target.location) { throw "Set environments.$Environment.location in .sdlc/config.json." }
    az group create --name $target.resourceGroup --location $target.location --output none
}

$outputs = az deployment group create `
    --resource-group $target.resourceGroup `
    --name $appName `
    --parameters "$root/infra/$appName.bicepparam" `
    --query properties.outputs --output json | ConvertFrom-Json

$publish = "$root/publish/$appName"
if (Test-Path $publish) { Remove-Item $publish -Recurse -Force }
dotnet publish "$root/src/$appName" --configuration Release --output $publish
Compress-Archive -Path "$publish/*" -DestinationPath "$publish.zip" -Force

az webapp deploy `
    --resource-group $target.resourceGroup `
    --name $outputs.webAppName.value `
    --src-path "$publish.zip" `
    --type zip `
    --output none

Write-Host "Deployed $appName to $($outputs.webAppUrl.value)"
