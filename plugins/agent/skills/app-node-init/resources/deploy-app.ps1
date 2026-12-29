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
$webAppName = "web-$($config.project.abbr)"
if ($appName -ne 'web') { $webAppName += "-$appName" }
$parameters = Get-Content ([IO.Path]::Combine($root, $ParameterFile)) -Raw
if ($parameters -match "(?m)^param env = '([^']+)'") { $webAppName += "-$($Matches[1])" }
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

# The app can take a while to start after a deployment.
foreach ($attempt in 1..20) {
    try { $status = (Invoke-WebRequest "https://$hostName/health" -SkipHttpErrorCheck -TimeoutSec 30).StatusCode }
    catch { $status = $_.Exception.Message }
    if ($status -eq 200) { break }
    if ($attempt -eq 20) { throw "https://$hostName/health is not healthy. Last result: $status" }
    Start-Sleep -Seconds 10
}

Write-Host "Deployed $appName to https://$hostName"
