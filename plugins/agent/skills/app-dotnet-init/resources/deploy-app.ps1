#Requires -Version 7.4
[CmdletBinding()]
param([string]$ParameterFile = 'infra/main.bicepparam')

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$appName = '<app-name>'
$root = Split-Path $PSScriptRoot
$config = Get-Content "$root/.sdlc/config.json" -Raw | ConvertFrom-Json
# main.<env>.bicepparam deploys to <env>, main.bicepparam to the default environment.
$Environment = if ((Split-Path $ParameterFile -Leaf) -match '^main\.(.+)\.bicepparam$') { $Matches[1] } else { $config.defaultEnvironment }
$target = $config.environments.$Environment
if (-not $target) { throw "Environment '$Environment' is not in .sdlc/config.json." }

# Must match the web app name in the Bicep.
$webAppName = "web-$($config.project.abbr)-$appName"
$parameters = Get-Content ([IO.Path]::Combine($root, $ParameterFile)) -Raw
if ($parameters -match "(?m)^param env = '([^']+)'") { $webAppName += "-$($Matches[1])" }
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
