// Reference only: do not copy this file into infra/. Merge these parts into the project's
// existing Bicep, usually infra/main.bicep:
//   - parameters: reuse the ones already there, and add only what is missing
//   - plan: reuse the project's plan, or declare it once
//   - logs: use the project's Log Analytics workspace, or drop logsWorkspaceId if it has none
//   - module: one block per web app, calling infra/modules/web-app.bicep

@description('Short project code, used in resource names.')
param projectAbbr string

@description('Environment in resource names, for example test. Blank leaves it out.')
param env string = ''

@description('Region for all resources.')
param location string = resourceGroup().location

@description('App Service plan SKU.')
param skuName string = 'B1'

var envSuffix = empty(env) ? '' : '-${env}'

// Shared by all web apps of the project.
resource plan 'Microsoft.Web/serverfarms@2024-11-01' = {
  name: 'asp-${projectAbbr}${envSuffix}'
  location: location
  kind: 'linux'
  sku: { name: skuName }
  properties: { reserved: true }
}

resource logs 'Microsoft.OperationalInsights/workspaces@2023-09-01' existing = {
  name: 'log-${projectAbbr}${envSuffix}'
}

// Rename webApp to the app name in camelCase, for example adminPortalApp.
// For the app named web, leave out -<app-name>.
module webApp 'modules/web-app.bicep' = {
  params: {
    name: 'web-${projectAbbr}-<app-name>${envSuffix}'
    location: location
    planId: plan.id
    linuxFxVersion: 'DOTNETCORE|10.0'
    alwaysOn: plan.sku.name != 'F1'
    logsWorkspaceId: logs.id
  }
}
