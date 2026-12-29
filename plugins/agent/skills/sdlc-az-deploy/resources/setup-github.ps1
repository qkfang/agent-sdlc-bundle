#Requires -Version 7.4
# Creates a dummy AZURE_CREDENTIALS secret. Never overwrites a secret.
# environmentMode in .sdlc/config.json: 'single' uses a repository secret; 'env' uses a secret of the GitHub
# environment -Environment (default: defaultEnvironment), which is created.
param([string]$Environment)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot
$config = Get-Content "$root/.sdlc/config.json" -Raw | ConvertFrom-Json
$configName = if ($Environment) { $Environment } else { $config.defaultEnvironment }
if (-not $config.environments.$configName) { throw "Environment '$configName' is not in .sdlc/config.json." }
if ($config.environmentMode -eq 'single' -and $configName -ne $config.defaultEnvironment) {
    throw "environmentMode in .sdlc/config.json is 'single'. Set it to 'env' to use environment '$configName'."
}
# Without environmentMode, -Environment decides.
$githubEnvironment = if ($config.environmentMode -eq 'env') { $configName } elseif (-not $config.environmentMode) { $Environment }

Push-Location $root
try {
    $repo = gh repo view --json nameWithOwner --jq .nameWithOwner

    $hasEnvironment = $false
    if ($githubEnvironment) {
        try {
            $hasEnvironment = $githubEnvironment -in @(gh api "repos/$repo/environments" --paginate --jq '.environments[].name')
            # Only create a missing one, so the settings of an existing environment are not touched.
            if (-not $hasEnvironment) {
                gh api --method PUT "repos/$repo/environments/$githubEnvironment" --silent
                $hasEnvironment = $true
            }
            Write-Host "GitHub environment '$githubEnvironment' exists in $repo."
        } catch {
            Write-Warning "Could not create environment '$githubEnvironment', so a repository secret is used. Private repositories need GitHub Pro, Team or Enterprise for environments."
        }
    }
    $secretScope = @(if ($hasEnvironment) { '--env', $githubEnvironment })

    $secrets = @(gh secret list --json name --jq '.[].name')
    if ($hasEnvironment) { $secrets += @(gh secret list --env $githubEnvironment --json name --jq '.[].name') }
    # A new secret would override an organization secret of the same name. Personal repositories have none.
    try { $secrets += @(gh api "repos/$repo/actions/organization-secrets" --paginate --jq '.secrets[].name' 2>$null) } catch {}

    if ('AZURE_CREDENTIALS' -in $secrets) {
        Write-Host 'AZURE_CREDENTIALS already exists. Kept it.'
    } else {
        '{"clientId":"dummy","clientSecret":"dummy","subscriptionId":"dummy","tenantId":"dummy"}' |
            gh secret set AZURE_CREDENTIALS @secretScope
        Write-Warning 'AZURE_CREDENTIALS is a dummy value. Replace it with ./script/set-azure-secret.ps1 before running a workflow.'
    }
} finally {
    Pop-Location
}
