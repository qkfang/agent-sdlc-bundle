@description('Name of the web app.')
param name string

@description('Region of the web app.')
param location string

@description('Resource ID of the Linux App Service plan.')
param planId string

@description('Runtime stack, for example DOTNETCORE|10.0 or NODE|24-lts.')
param linuxFxVersion string

@description('Keep the app loaded. The F1 plan does not support it.')
param alwaysOn bool = true

@description('Non-secret app settings. When empty, the settings of the web app are left as they are.')
param appSettings { name: string, value: string }[] = []

@description('Resource ID of the Log Analytics workspace for the app logs. Blank sends none.')
param logsWorkspaceId string = ''

resource web 'Microsoft.Web/sites@2024-11-01' = {
  name: name
  location: location
  identity: { type: 'SystemAssigned' }
  properties: {
    serverFarmId: planId
    httpsOnly: true
    siteConfig: {
      linuxFxVersion: linuxFxVersion
      alwaysOn: alwaysOn
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
      healthCheckPath: '/health'
      appSettings: empty(appSettings) ? null : appSettings
    }
  }

  // Publishing needs an Entra sign-in, not a username and password.
  resource ftpBasicAuth 'basicPublishingCredentialsPolicies' = {
    name: 'ftp'
    properties: { allow: false }
  }

  resource scmBasicAuth 'basicPublishingCredentialsPolicies' = {
    name: 'scm'
    properties: { allow: false }
  }
}

resource diagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = if (!empty(logsWorkspaceId)) {
  scope: web
  name: 'logs'
  properties: {
    workspaceId: logsWorkspaceId
    logs: [
      { category: 'AppServiceConsoleLogs', enabled: true }
      { category: 'AppServiceHTTPLogs', enabled: true }
      { category: 'AppServicePlatformLogs', enabled: true }
    ]
  }
}

@description('Object ID of the app identity, for role assignments.')
output principalId string = web.identity.principalId
