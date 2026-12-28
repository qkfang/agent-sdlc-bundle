#Requires -Version 7.4
# Creates a dummy AZURE_CREDENTIALS secret. Never overwrites a secret.
# Without -Environment it is a repository secret; with it, a secret of that GitHub environment, which is created.
param([string]$Environment)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot
$config = Get-Content "$root/.sdlc/config.json" -Raw | ConvertFrom-Json
if ($Environment -and -not $config.environments.$Environment) { throw "Environment '$Environment' is not in .sdlc/config.json." }

Push-Location $root
try {
    $repo = gh repo view --json nameWithOwner --jq .nameWithOwner

    $hasEnvironment = $false
    if ($Environment) {
        try {
            $hasEnvironment = $Environment -in @(gh api "repos/$repo/environments" --paginate --jq '.environments[].name')
            # Only create a missing one, so the settings of an existing environment are not touched.
            if (-not $hasEnvironment) {
                gh api --method PUT "repos/$repo/environments/$Environment" --silent
                $hasEnvironment = $true
            }
            Write-Host "GitHub environment '$Environment' exists in $repo."
        } catch {
            Write-Warning "Could not create environment '$Environment', so a repository secret is used. Private repositories need GitHub Pro, Team or Enterprise for environments."
        }
    }
    $secretScope = @(if ($hasEnvironment) { '--env', $Environment })

    $secrets = @(gh secret list --json name --jq '.[].name')
    if ($hasEnvironment) { $secrets += @(gh secret list --env $Environment --json name --jq '.[].name') }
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
