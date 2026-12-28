using './main.bicep'

var config = loadJsonContent('../.sdlc/config.json')
// deploy/deploy.ps1 sets DEPLOY_ENVIRONMENT.
var target = config.environments[readEnvironmentVariable('DEPLOY_ENVIRONMENT', config.defaultEnvironment)]

param projectAbbr = config.project.abbr
param env = union({ variables: { ENV: '' } }, target).variables.ENV
