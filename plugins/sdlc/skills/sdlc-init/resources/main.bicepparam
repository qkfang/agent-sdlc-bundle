using './main.bicep'

var config = loadJsonContent('../.sdlc/config.json')

param projectAbbr = config.project.abbr
