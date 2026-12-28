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
Remove-Item $publish, "$publish.zip" -Recurse -Force -ErrorAction Ignore
New-Item -ItemType Directory $publish | Out-Null
Get-ChildItem "$root/src/$appName" -Force -Exclude node_modules, .env* |
    Copy-Item -Destination $publish -Recurse
npm --prefix $publish ci --omit=dev
# Unlike Compress-Archive, this keeps the dot-files in node_modules.
[IO.Compression.ZipFile]::CreateFromDirectory($publish, "$publish.zip")

az webapp deploy `
    --resource-group $target.resourceGroup `
    --name $outputs.webAppName.value `
    --src-path "$publish.zip" `
    --type zip `
    --output none

Write-Host "Deployed $appName to $($outputs.webAppUrl.value)"
