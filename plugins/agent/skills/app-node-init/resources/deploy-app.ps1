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
Remove-Item $publish, "$publish.zip" -Recurse -Force -ErrorAction Ignore
New-Item -ItemType Directory $publish | Out-Null
Get-ChildItem "$root/src/$appName" -Force -Exclude node_modules, .env* |
    Copy-Item -Destination $publish -Recurse
npm --prefix $publish ci --omit=dev
# Unlike Compress-Archive, this keeps the dot-files in node_modules.
[IO.Compression.ZipFile]::CreateFromDirectory($publish, "$publish.zip")

az webapp deploy `
    --resource-group $target.resourceGroup `
    --name $webAppName `
    --src-path "$publish.zip" `
    --type zip `
    --output none

Write-Host "Deployed $appName to https://$hostName"
