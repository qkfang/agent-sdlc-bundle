using './main.bicep'

var config = loadJsonContent('../.sdlc/config.json')

param projectAbbr = config.project.abbr

param logRetentionInDays = 30

param vnetAddressPrefix = '10.0.0.0/16'
param subnets = [
  { name: 'default', addressPrefix: '10.0.0.0/24' }
]

param storageSkuName = 'Standard_LRS'
param storageContainers = []

param cosmosContainers = [
  { name: 'items', partitionKey: '/userId' }
]

param vmSize = 'Standard_B2s_v2'
param vmSshPublicKey = '<ssh-public-key>'
