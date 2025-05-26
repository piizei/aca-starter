targetScope = 'subscription'

param acrName string = 'acr${salt}'
@description('Build ID, will be added to the tags of all resources. If not provided, defaults to "local"')
param buildId string = 'local'

@description('Container configuration object loaded from containers-config.json')
param containersConfig object = {}

@description('Skip container apps deployment on first run')
param skipContainerApps bool = false

@description('The image to use for the frontend container, this will be filled from azd through the parameter file')
param frontendImage string = ''

param projectName string = 'example-app'

// images for additional container services
@description('The image to use for the backend container')
param backendImage string = ''
@description('The image to use for the processing-service container')
param processingImage string = ''
@description('The image to use for the mongodb container')
param mongodbImage string = 'mongo:latest'

param environmentName string
param location string

@description('Virtual Network Name')
param virtualNetworkName string = 'vnet-${salt}'

@description('Virtual Network Address Prefix')
param vnetAddressPrefix string = '192.168.0.0/16'

@description('Container App Subnet Address Prefix')
param containerAppSubnetPrefix string = cidrSubnet(vnetAddressPrefix, 23, 0)

@description('Resource Subnet Address Prefix')
param resourceSubnetPrefix string = cidrSubnet(vnetAddressPrefix, 24, 2)

@description('Private Endpoint Subnet Address Prefix')
param privateEndpointSubnetPrefix string = cidrSubnet(vnetAddressPrefix, 24, 3)

@description('Bastion Subnet Address Prefix')
param bastionAddressPrefix string = cidrSubnet(vnetAddressPrefix, 24, 4)


param useManagedIdentity bool = true

@description('Whether to create a private DNS zone for the river')
param createPrivateDnsZone bool = true

@description('Whether to use container app network delegation. Only required if you use workload profiles')
param caenvDelegation bool = false

param publicContainerApp bool = true
param resourceGroupName string = 'rg-${projectName}-${salt}-${environmentName}'

@description('The principal ID of a local user that should have access to Azure Service. Only use it for developer, leave empty otherwise (e.g. use: az ad signed-in-user show --query id --output tsv)')
param localPrincipalId string
var effectiveLocalPrincipalId = localPrincipalId == 'none' ? '' : localPrincipalId


@description('The salt to use for the resource names. If not provided, a random salt will be generated')
param newSalt string

param salt string =  newSalt == '' ? substring((uniqueString(subscription().id, projectName, environmentName)), 0, 6): newSalt

@description('Set of tags to apply to all resources.')
param tags object = {
  project: projectName
  buildId: buildId
  'azd-env-name': environmentName
}

@description('Whether to use private links for the river')
param usePrivateLinks bool
param useWorkloadProfiles bool = true


@description('Whether to deploy the development queue')
param deployDevelopmentQueue bool

param applicationIdentityName string = 'app-identity-${salt}'

resource rg 'Microsoft.Resources/resourceGroups@2020-06-01' = {
  name: resourceGroupName
  location: location
  tags: tags
}

module networkModule 'networks.bicep' = {
  scope: rg
  name: 'networkModule'
  params: {
    location: location
    tags: tags
    vnetName: virtualNetworkName
    vnetAddressPrefix: vnetAddressPrefix
    containerAppSubnetPrefix: containerAppSubnetPrefix
    resourceSubnetPrefix: resourceSubnetPrefix
    privateEndpointSubnetPrefix: privateEndpointSubnetPrefix
    bastionAddressPrefix: bastionAddressPrefix
    usePrivateLinks: usePrivateLinks
    caenvDelegation: caenvDelegation
  }
}

@description('The URL of the OpenID Connect issuer, leave empty to disable')
param oidcIssuerUrl string

@description('The client ID of the OpenID Connect application, leave empty to disable (for aca authentication)')
param oidcClientId string

@secure()
@description('The client secret of the OpenID Connect application, leave empty to disable')
param oidcClientSecret string



module identity 'identity.bicep' = {
  scope: rg
  name: 'identity'
  params: {
    location: location
    tags: tags
    applicationIdentityName: applicationIdentityName
  }
}


module app 'app.bicep' = {
  scope: rg
  name: 'example-app'
  params: {    
    acrName: acrName
    localPrincipalId: effectiveLocalPrincipalId
    oidcClientId: oidcClientId
    oidcClientSecret: oidcClientSecret
    oidcIssuerUrl: oidcIssuerUrl
    useWorkloadProfiles: useWorkloadProfiles
    containersConfig: containersConfig
    frontendImage: frontendImage
    processingImage: processingImage
    backendImage: backendImage
    mongodbImage: mongodbImage
    salt: salt
    tags: tags
    publicContainerApps: publicContainerApp
    location: location
    projectName: projectName
    environmentName: environmentName
    usePrivateLinks: usePrivateLinks
    useManagedIdentity: useManagedIdentity
    createPrivateDnsZone: createPrivateDnsZone
    deployDevelopmentQueue: deployDevelopmentQueue
    skipContainerApps: skipContainerApps
    applicationIdentityPrincipalId: identity.outputs.principalId
    applicationIdentityClientId: identity.outputs.clientId
    applicationIdentityId: identity.outputs.id
    // Newly added network parameters from network module
    vnetId: networkModule.outputs.vnetId
    containerAppSubnetId: networkModule.outputs.containerAppSubnetId
    privateEndpointSubnetId: networkModule.outputs.privateEndpointSubnetId
    resourceSubnetId: networkModule.outputs.resourceSubnetId
    bastionSubnetId: networkModule.outputs.bastionSubnetId
  }
}

output DATABASE_NAME string = 'postgres'
output DATABASE_SCHEMA string = 'public'

output APPLICATIONINSIGHTS_CONNECTION_STRING string = app.outputs.APPLICATIONINSIGHTS_CONNECTION_STRING
output AZURE_CONTAINER_REGISTRY_ENDPOINT string = app.outputs.AZURE_CONTAINER_REGISTRY_ENDPOINT
output AZURE_ENV_NAME string = environmentName
output AZURE_STORAGE_ACCOUNT string = app.outputs.AZURE_STORAGE_ACCOUNT
output AZURE_RESOURCE_GROUP string = resourceGroupName
output RESOURCE_GROUP_ID string = rg.id
output LOG_LEVEL string = app.outputs.LOG_LEVEL
output QUEUE_NAME string = deployDevelopmentQueue ? app.outputs.DEV_QUEUE_NAME : app.outputs.QUEUE_NAME
output OTEL_SERVICE_NAME string = projectName
output OTEL_RESOURCE_ATTRIBUTES string = 'service.namespace=${resourceGroupName},service.instance.id=${projectName}-local'
output STORAGE_CONTAINER_NAME string = app.outputs.STORAGE_CONTAINER_NAME
output STORAGE_ACCOUNT_NAME string = app.outputs.STORAGE_ACCOUNT_NAME
output PRINCIPAL_ID string = identity.outputs.principalId
