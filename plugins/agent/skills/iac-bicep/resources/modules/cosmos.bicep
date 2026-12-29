@description('Cosmos DB account name: lowercase letters, numbers and hyphens, unique across Azure.')
param name string

@description('Region of the account.')
param location string

@description('Database name.')
param databaseName string

@description('Containers of the database.')
param containers { name: string, partitionKey: string }[]

@description('Entra object IDs that may read and write the data, such as the app identity and your user.')
param dataContributorIds string[] = []

resource account 'Microsoft.DocumentDB/databaseAccounts@2024-11-15' = {
  name: name
  location: location
  kind: 'GlobalDocumentDB'
  properties: {
    databaseAccountOfferType: 'Standard'
    capabilities: [{ name: 'EnableServerless' }]
    locations: [{ locationName: location, failoverPriority: 0 }]
    consistencyPolicy: { defaultConsistencyLevel: 'Session' }
    disableLocalAuth: true
    minimalTlsVersion: 'Tls12'
    // Restore to any point in the last 7 days, at no extra cost.
    backupPolicy: { type: 'Continuous', continuousModeProperties: { tier: 'Continuous7Days' } }
  }

  resource database 'sqlDatabases' = {
    name: databaseName
    properties: {
      resource: { id: databaseName }
    }

    resource container 'containers' = [
      for item in containers: {
        name: item.name
        properties: {
          resource: {
            id: item.name
            partitionKey: { paths: [item.partitionKey], kind: 'Hash' }
          }
        }
      }
    ]
  }
}

// The built-in Cosmos DB Data Contributor role.
var dataContributor = '${account.id}/sqlRoleDefinitions/00000000-0000-0000-0000-000000000002'

// One at a time, because Cosmos DB rejects parallel role changes.
@batchSize(1)
resource access 'Microsoft.DocumentDB/databaseAccounts/sqlRoleAssignments@2024-11-15' = [
  for id in dataContributorIds: {
    parent: account
    name: guid(account.id, id, dataContributor)
    properties: {
      principalId: id
      roleDefinitionId: dataContributor
      scope: account.id
    }
  }
]

output endpoint string = account.properties.documentEndpoint
output name string = account.name
