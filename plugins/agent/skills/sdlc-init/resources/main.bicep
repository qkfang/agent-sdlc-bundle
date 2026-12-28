@description('Short project code, used in resource names.')
param projectAbbr string

@description('Environment in resource names, for example test. Blank leaves it out.')
param env string = ''

@description('Region for all resources.')
param location string = resourceGroup().location

var envSuffix = empty(env) ? '' : '-${env}'

resource logs 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: 'log-${projectAbbr}${envSuffix}'
  location: location
  properties: {
    sku: { name: 'PerGB2018' }
    retentionInDays: 30
  }
}

output logsName string = logs.name
