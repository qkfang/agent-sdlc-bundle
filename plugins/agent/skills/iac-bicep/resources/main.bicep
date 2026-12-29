// Reference entry point. Keep only the parameters and module blocks the project needs.
// For a web app, add the parts in the app.bicep of the app-dotnet-init or app-node-init skill.

@description('Short project code, used in resource names.')
param projectAbbr string

@description('Environment in resource names, for example test. Blank leaves it out.')
param env string = ''

@description('Region for all resources.')
param location string = resourceGroup().location

@description('Days to keep logs.')
param logRetentionInDays int

@description('Address space of the virtual network.')
param vnetAddressPrefix string

@description('Subnets of the virtual network. The VM goes in the first one.')
param subnets { name: string, addressPrefix: string }[]

@description('Storage account SKU.')
param storageSkuName string

@description('Blob containers to create.')
param storageContainers string[]

@description('Cosmos DB containers, with their partition key paths.')
param cosmosContainers { name: string, partitionKey: string }[]

@description('Size of the VM.')
param vmSize string

@description('SSH public key of the VM administrator.')
param vmSshPublicKey string

var envSuffix = empty(env) ? '' : '-${env}'

module log 'modules/log.bicep' = {
  params: {
    name: 'log-${projectAbbr}${envSuffix}'
    location: location
    retentionInDays: logRetentionInDays
  }
}

module network 'modules/network.bicep' = {
  params: {
    name: 'vnet-${projectAbbr}${envSuffix}'
    nsgName: 'nsg-${projectAbbr}${envSuffix}'
    location: location
    addressPrefix: vnetAddressPrefix
    subnets: subnets
  }
}

module storage 'modules/storage.bicep' = {
  params: {
    name: take(toLower('st${replace('${projectAbbr}${env}', '-', '')}${uniqueString(resourceGroup().id)}'), 24)
    location: location
    skuName: storageSkuName
    containers: storageContainers
  }
}

module cosmos 'modules/cosmos.bicep' = {
  params: {
    name: 'cosmos-${projectAbbr}${envSuffix}'
    location: location
    databaseName: 'app'
    containers: cosmosContainers
    // Add the web app identity, for example [webApp.outputs.principalId].
    dataContributorIds: []
  }
}

module vm 'modules/vm.bicep' = {
  params: {
    name: 'vm-${projectAbbr}${envSuffix}'
    location: location
    subnetId: network.outputs.subnetIds[0]
    size: vmSize
    sshPublicKey: vmSshPublicKey
  }
}

output logsName string = log.outputs.name
