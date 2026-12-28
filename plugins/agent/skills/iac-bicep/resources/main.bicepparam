using './main.bicep'

var config = loadJsonContent('../.sdlc/config.json')
// deploy/deploy.ps1 sets DEPLOY_ENVIRONMENT.
var target = config.environments[readEnvironmentVariable('DEPLOY_ENVIRONMENT', config.defaultEnvironment)]

param projectAbbr = config.project.abbr
param env = union({ variables: { ENV: '' } }, target).variables.ENV

param logRetentionInDays = 30

param vnetAddressPrefix = '10.0.0.0/16'
param subnets = [
  { name: 'default', addressPrefix: '10.0.0.0/24' }
]

param storageSkuName = 'Standard_LRS'
param storageContainers = []

param vmSize = 'Standard_B2s_v2'
param vmSshPublicKey = '<ssh-public-key>'
