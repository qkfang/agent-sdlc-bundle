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

# Must match the web app name in the Bicep.
$webAppName = "web-$($config.project.abbr)-$appName"
if ($target.variables.ENV) { $webAppName += "-$($target.variables.ENV)" }
# Fails here if the web app does not exist yet: run deploy/deploy.ps1 first.
$hostName = az webapp show --resource-group $target.resourceGroup --name $webAppName `
    --query defaultHostName --output tsv

$publish = "$root/publish/$appName"
if (Test-Path $publish) { Remove-Item $publish -Recurse -Force }
dotnet publish "$root/src/$appName" --configuration Release --output $publish
Compress-Archive -Path "$publish/*" -DestinationPath "$publish.zip" -Force

az webapp deploy `
    --resource-group $target.resourceGroup `
    --name $webAppName `
    --src-path "$publish.zip" `
    --type zip `
    --output none

Write-Host "Deployed $appName to https://$hostName"
