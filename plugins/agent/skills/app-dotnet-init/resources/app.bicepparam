using './<app-name>.bicep'

var config = loadJsonContent('../.sdlc/config.json')

param projectAbbr = config.project.abbr
param appName = '<app-name>'
