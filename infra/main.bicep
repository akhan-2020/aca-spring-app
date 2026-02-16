targetScope = 'subscription'

@minLength(1)
@maxLength(64)
@description('Name of the environment (e.g., dev, staging, prod)')
param environmentName string

@minLength(1)
@description('Primary location for all resources')
param location string

@description('Name of the application')
param appName string = 'aca-spring-app'

@description('Id of the user or app to assign application roles')
param principalId string = ''

var abbrs = loadJsonContent('./abbreviations.json')
var resourceToken = toLower(uniqueString(subscription().id, environmentName, location))
var tags = { 'azd-env-name': environmentName }

// Resource group
resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: '${abbrs.resourcesResourceGroups}${appName}-${environmentName}'
  location: location
  tags: tags
}

// Container Registry
module acr './modules/acr.bicep' = {
  name: 'acr'
  scope: rg
  params: {
    name: '${abbrs.containerRegistryRegistries}${resourceToken}'
    location: location
    tags: tags
  }
}

// Container Apps Environment
module containerAppsEnvironment './modules/environment.bicep' = {
  name: 'container-apps-environment'
  scope: rg
  params: {
    name: '${abbrs.appManagedEnvironments}${appName}-${environmentName}'
    location: location
    tags: tags
  }
}

// Container App
module containerApp './modules/containerapp.bicep' = {
  name: 'container-app'
  scope: rg
  params: {
    name: appName
    location: location
    tags: tags
    environmentId: containerAppsEnvironment.outputs.id
    containerRegistryName: acr.outputs.name
    containerImage: 'nginx:latest' // Placeholder - will be updated by azd deploy
    principalId: principalId
  }
}

// Outputs
output AZURE_LOCATION string = location
output AZURE_CONTAINER_REGISTRY_ENDPOINT string = acr.outputs.loginServer
output AZURE_CONTAINER_REGISTRY_NAME string = acr.outputs.name
output CONTAINER_APP_NAME string = containerApp.outputs.name
output CONTAINER_APP_URL string = containerApp.outputs.url
