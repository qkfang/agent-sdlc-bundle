@description('Short project code, used in resource names.')
param projectAbbr string

@description('Region for all resources.')
param location string = resourceGroup().location

resource logs 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: 'log-${projectAbbr}'
  location: location
  properties: {
    sku: { name: 'PerGB2018' }
    retentionInDays: 30
  }
}

output logsName string = logs.name
