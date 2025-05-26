param buildId string = 'local'

param projectName string = 'river'
// Create a short, unique suffix, that will be unique to each resource group
param salt string = substring(uniqueString(subscription().id, environmentName), 0, 4)

param environmentName string

@description('Container configuration object loaded from containers-config.json')
param containersConfig object = {}

@description('Skip container apps deployment on first run')
param skipContainerApps bool = false

param frontendImage string = ''
param processingImage string = ''
param backendImage string = ''
param mongodbImage string = ''



param useManagedIdentity bool = true
param createPrivateDnsZone bool = false
param publicContainerApps bool
param localPrincipalId string



param azureTenantId string = ''

@description('Set of tags to apply to all resources.')
param tags object = {
  environment: environmentName
  project: projectName
  buildId: buildId
  'azd-env-name': environmentName
}

@description('Azure region used for the deployment of all resources.')
param location string = resourceGroup().location

param oidcIssuerUrl string
param oidcClientId string

@secure()
param oidcClientSecret string

// Jump Host parameters
@description('Deploy a Bastion jumphost to access the network-isolated environment?')
param deployJumphost bool = false

param usePrivateLinks bool = false

param useWorkloadProfiles bool = true

@description('Jumphost virtual machine username')
param vmJumpboxUsername string = 'azureadmin'

@secure()
@description('Jumphost virtual machine password')
param vmJumpboxPassword string = ''


@description('VM size for the jumphost virtual machine.')
param defaultVmSize string = 'Standard_DS2_v2'

// Container App
param defaultImage string = 'mcr.microsoft.com/azuredocs/containerapps-helloworld:latest'

// Simple container configuration approach
var containers = !empty(containersConfig) && contains(containersConfig, 'containerApps') ? containersConfig.containerApps : {
  frontend: {
    imageWithTag: skipContainerApps ? defaultImage : frontendImage
    targetPort: 8080
    ingress: { external: true }
    scaling: { minReplicas: 1, maxReplicas: 1 }
    resources: { cpu: '1.0', memory: '2Gi' }
    probes: [
      {
        type: 'Startup'
        httpGet: { path: '/health/startup', port: 8080, scheme: 'HTTP' }
        failureThreshold: 3
        initialDelaySeconds: 10
        periodSeconds: 50
        timeoutSeconds: 10
      }
      {
        type: 'Readiness'
        httpGet: { path: '/health/readiness', port: 8080, scheme: 'HTTP' }
        failureThreshold: 3
        initialDelaySeconds: 10
        periodSeconds: 50
        timeoutSeconds: 10
      }
      {
        type: 'Liveness'
        httpGet: { path: '/health/liveness', port: 8080, scheme: 'HTTP' }
        failureThreshold: 3
        initialDelaySeconds: 10
        periodSeconds: 50
        timeoutSeconds: 10
      }
    ]
    env: []
  }
  'processing-service': {
    imageWithTag: skipContainerApps ? defaultImage : processingImage
    targetPort: 8080
    ingress: { external: false }
    scaling: { minReplicas: 1, maxReplicas: 2 }
    resources: { cpu: '1.0', memory: '2Gi' }
    probes: [
      {
        type: 'Startup'
        httpGet: { path: '/health/startup', port: 8080, scheme: 'HTTP' }
        failureThreshold: 3
        initialDelaySeconds: 10
        periodSeconds: 50
        timeoutSeconds: 10
      }
      {
        type: 'Readiness'
        httpGet: { path: '/health/readiness', port: 8080, scheme: 'HTTP' }
        failureThreshold: 3
        initialDelaySeconds: 10
        periodSeconds: 50
        timeoutSeconds: 10
      }
      {
        type: 'Liveness'
        httpGet: { path: '/health/liveness', port: 8080, scheme: 'HTTP' }
        failureThreshold: 3
        initialDelaySeconds: 10
        periodSeconds: 50
        timeoutSeconds: 10
      }
    ]
    env: []
  }
  backend: {
    imageWithTag: skipContainerApps ? defaultImage : backendImage
    targetPort: 8080
    ingress: { external: false }
    scaling: { minReplicas: 1, maxReplicas: 1 }
    resources: { cpu: '1.0', memory: '2Gi' }
    probes: []
    env: []
  }
}

// Simple container configuration approach - merge defaults with user config
var defaultContainerConfig = {
  targetPort: null
  ingress: { external: false, allowInsecure: false }
  scaling: { minReplicas: 1, maxReplicas: 1 }
  resources: { cpu: '1.0', memory: '2Gi' }
  probes: []
  env: []
  volumes: []
}

// Process each container individually for better Bicep compatibility
var frontendContainer = union(defaultContainerConfig, contains(containers, 'frontend') ? containers.frontend : {}, {
  imageWithTag: !empty(frontendImage) ? frontendImage : (contains(containers, 'frontend') && contains(containers.frontend, 'image') && !empty(containers.frontend.image) ? containers.frontend.image : defaultImage)
})

var backendContainer = union(defaultContainerConfig, contains(containers, 'backend') ? containers.backend : {}, {
  imageWithTag: !empty(backendImage) ? backendImage : (contains(containers, 'backend') && contains(containers.backend, 'image') && !empty(containers.backend.image) ? containers.backend.image : defaultImage)
})

var processingContainer = union(defaultContainerConfig, contains(containers, 'processing-service') ? containers['processing-service'] : {}, {
  imageWithTag: !empty(processingImage) ? processingImage : (contains(containers, 'processing-service') && contains(containers['processing-service'], 'image') && !empty(containers['processing-service'].image) ? containers['processing-service'].image : defaultImage)
})

var mongodbContainer = union(defaultContainerConfig, contains(containers, 'mongodb') ? containers.mongodb : {}, {
  imageWithTag: !empty(mongodbImage) ? mongodbImage : (contains(containers, 'mongodb') && contains(containers.mongodb, 'image') && !empty(containers.mongodb.image) ? containers.mongodb.image : 'mongo:latest')
})

// Create processed containers object
var processedContainers = {
  frontend: frontendContainer
  backend: backendContainer
  'processing-service': processingContainer
  mongodb: mongodbContainer
}

param acrName string = 'acr${salt}'

var blobContainerName = 'blob${salt}'
var enableOidcAuth = false // !empty(oidcIssuerUrl) && !empty(oidcClientId) && !empty(oidcClientSecret)
param queueName string = 'tasks${salt}'
param logAnalyticsWorkspaceName string = 'law-${salt}'
param applicationInsightsName string = 'appi-${salt}'

resource logAnalyticsWorkspace 'Microsoft.OperationalInsights/workspaces@2021-06-01' = {
  name: logAnalyticsWorkspaceName
  location: location
  properties: {
    sku: {
      name: 'PerGB2018'
    }
    retentionInDays: 30
    publicNetworkAccessForIngestion: 'Enabled'
    publicNetworkAccessForQuery: 'Enabled'
  }
}

resource applicationInsights 'Microsoft.Insights/components@2020-02-02' = {
  name: applicationInsightsName
  location: location
  tags: tags
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: logAnalyticsWorkspace.id
    Flow_Type: 'Bluefield'
  }
}


param applicationIdentityPrincipalId string
param applicationIdentityClientId string
param applicationIdentityId string

var acrPullRole = resourceId('Microsoft.Authorization/roleDefinitions', '7f951dda-4ed3-4680-a7ca-43fe172d538d')
var storageRole = resourceId('Microsoft.Authorization/roleDefinitions', 'ba92f5b4-2d11-453d-a403-e96b0029c9fe')
var storageBlobDataOwnerRole = resourceId('Microsoft.Authorization/roleDefinitions', 'b7e6dc6d-f1e8-4753-8033-0f276bb0955b')
var storageQueueDataContributorRole = resourceId(
  'Microsoft.Authorization/roleDefinitions',
  '974c5e8b-45b9-4653-ba55-5f855dd0fb88'
)

resource uaiRbac 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (useManagedIdentity) {
  name: guid(resourceGroup().id, applicationIdentityId, acrPullRole)
  scope: containerRegistry
  properties: {
    roleDefinitionId: acrPullRole
    principalId: applicationIdentityPrincipalId
    principalType: 'ServicePrincipal'
  }
}


resource uaiRbacStorage 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (useManagedIdentity) {
  name: guid(resourceGroup().id, applicationIdentityId, storageRole)
  scope: storage
  properties: {
    roleDefinitionId: storageRole
    principalId: applicationIdentityPrincipalId
    principalType: 'ServicePrincipal'
  }
}

resource uaiRbacStorageDataOwner 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (useManagedIdentity) {
  name: guid(resourceGroup().id, applicationIdentityId, storageBlobDataOwnerRole)
  scope: storage
  properties: {
    roleDefinitionId: storageBlobDataOwnerRole
    principalId: applicationIdentityPrincipalId
    principalType: 'ServicePrincipal'
  }
}

resource uaiRbacQueue 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (useManagedIdentity) {
  name: guid(resourceGroup().id, applicationIdentityId, storageQueueDataContributorRole)
  scope: storage
  properties: {
    roleDefinitionId: storageQueueDataContributorRole
    principalId: applicationIdentityPrincipalId
    principalType: 'ServicePrincipal'
  }
}

resource localPrincipalStorageAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (useManagedIdentity && length(localPrincipalId) > 0) {
  name: guid(resourceGroup().id, localPrincipalId, storageRole)
  scope: storage
  properties: {
    roleDefinitionId: storageRole
    principalId: localPrincipalId
    principalType: 'User'
  }
}

resource localPrincipalBlobDataOwnerAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (useManagedIdentity && length(localPrincipalId) > 0) {
  name: guid(resourceGroup().id, localPrincipalId, storageBlobDataOwnerRole)
  scope: storage
  properties: {
    roleDefinitionId: storageBlobDataOwnerRole
    principalId: localPrincipalId
    principalType: 'User'
  }
}

resource localPrincipalQueueDataContributorAssignment 'Microsoft.Authorization/roleAssignments@2022-04-01' = if (useManagedIdentity && length(localPrincipalId) > 0) {
  name: guid(resourceGroup().id, localPrincipalId, storageQueueDataContributorRole)
  scope: storage
  properties: {
    roleDefinitionId: storageQueueDataContributorRole
    principalId: localPrincipalId
    principalType: 'User'
  }
}


param vnetId string
param containerAppSubnetId string
param privateEndpointSubnetId string
param resourceSubnetId string
param bastionSubnetId string

resource containerRegistry 'Microsoft.ContainerRegistry/registries@2021-09-01' = {
  name: acrName
  location: location
  tags: tags
  sku: {
    name: 'Premium'
  }
  properties: {
    adminUserEnabled: true
    dataEndpointEnabled: false
    networkRuleBypassOptions: 'AzureServices'
    networkRuleSet: {
      defaultAction: 'Allow'
      ipRules: []
          }
    policies: {
      quarantinePolicy: {
        status: 'disabled'
      }
      retentionPolicy: {
        status: 'enabled'
        days: 7
      }
      trustPolicy: {
        status: 'disabled'
        type: 'Notary'
      }
    }
    publicNetworkAccess: 'Enabled'
    zoneRedundancy: 'Disabled'
  }
}



@description('The name of the Bastion public IP address')
param bastionPublicIpName string = 'pip-bastion'

@description('The name of the Bastion host')
param bastionHostName string = 'bastion-jumpbox'

resource publicIpAddressForBastion 'Microsoft.Network/publicIPAddresses@2022-01-01' = if (deployJumphost) {
  name: bastionPublicIpName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

// Create the Bastion host
resource bastionHost 'Microsoft.Network/bastionHosts@2022-01-01' = if (deployJumphost) {
  name: bastionHostName
  location: location
  tags: tags
  sku: {
    name: 'Basic'
  }
  properties: {
    ipConfigurations: [
      {
        name: 'IpConf'
        properties: {
          subnet: {
            id: bastionSubnetId
          }
          publicIPAddress: {
            id: publicIpAddressForBastion.id
          }
        }
      }
    ]
  }
}

param storageAccountName string = 'st${salt}'
resource storage 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: storageAccountName
  location: location
  tags: tags
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    allowBlobPublicAccess: usePrivateLinks ? false : true
    allowCrossTenantReplication: false
    allowSharedKeyAccess: false
    encryption: {
      keySource: 'Microsoft.Storage'
      requireInfrastructureEncryption: false
      services: {
        blob: {
          enabled: true
          keyType: 'Account'
        }
        file: {
          enabled: true
          keyType: 'Account'
        }
        queue: {
          enabled: true
          keyType: 'Service'
        }
        table: {
          enabled: true
          keyType: 'Service'
        }
      }
    }
    isHnsEnabled: false
    isNfsV3Enabled: false
    keyPolicy: {
      keyExpirationPeriodInDays: 7
    }
    largeFileSharesState: 'Disabled'
    minimumTlsVersion: 'TLS1_2'
    networkAcls: {
      bypass: 'AzureServices'
      defaultAction: 'Deny'  // Keep as Deny to enforce VNet-only access
      virtualNetworkRules: (!usePrivateLinks) ? [
        {
          id: containerAppSubnetId
          action: 'Allow'
        }
      ] : []
      ipRules: []
    }
    supportsHttpsTrafficOnly: true
  }
  resource blobService 'blobServices' existing = {
    name: 'default'

    resource container 'containers' = {
      name: blobContainerName
    }
    resource tokenStore 'containers' = {
      name: 'tokenstore'  // Changed from 'tokenStore' to 'tokenstore'
    }

  }
  
  resource queueServices 'queueServices' existing = {
    name: 'default'
  }
}


@description('Deploy development queue')
param deployDevelopmentQueue bool = false

var devQueueName = '${queueName}dev'

@description('Queue names')
var queueNames = deployDevelopmentQueue ? [queueName, devQueueName] : [queueName]

// Create queues using a loop
resource queues 'Microsoft.Storage/storageAccounts/queueServices/queues@2022-09-01' = [for queueName in queueNames: {
  parent: storage::queueServices
  name: queueName
}]

// Create event subscriptions using a loop
resource blobEventSubscriptions 'Microsoft.EventGrid/eventSubscriptions@2023-06-01-preview' = [for (queueName, index) in queueNames: {
  name: 'blobEventsSubscription-${queueName}'
  scope: storage
  properties: {
    destination: {
      endpointType: 'StorageQueue'
      properties: {
        resourceId: storage.id
        queueName: queueName
        queueMessageTimeToLiveInSeconds: 3600
      }
    }
    filter: {
      includedEventTypes: [
        'Microsoft.Storage.BlobCreated'
        'Microsoft.Storage.BlobDeleted'
        'Microsoft.Storage.BlobPropertiesUpdated'
        'Microsoft.Storage.BlobRenamed'
      ]
    }
    eventDeliverySchema: 'CloudEventSchemaV1_0'
  }
}]

output AZURE_BLOB_STORAGE_ENDPOINT string = storage.properties.primaryEndpoints.blob
output AZURE_BLOB_CONTAINER_NAME string = blobContainerName

var blobPrivateEndpointName = 'ple-${salt}-st-blob'

module blobPrivateEndpoint 'privateEndpoint.bicep' = if (usePrivateLinks) {
  name: blobPrivateEndpointName
  params: {
    dnsZoneName: 'privatelink.blob.${az.environment().suffixes.storage}'
    tags: tags
    groupIds: [
      'blob'
    ]
    location: location
    name: blobPrivateEndpointName
    subnetId: privateEndpointSubnetId
    vnetId: vnetId
    privateLinkServiceId: storage.id
    createPrivateDnsZone: createPrivateDnsZone
  }
}
var queuePrivateEndpointName = 'ple-${salt}-st-queue'
module queuePrivateEndpoint 'privateEndpoint.bicep' = if (usePrivateLinks) {
  name: queuePrivateEndpointName
  params: {
    dnsZoneName: 'privatelink.queue.${az.environment().suffixes.storage}'
    tags: tags
    groupIds: [
      'queue'
    ]
    location: location
    name: queuePrivateEndpointName
    subnetId: privateEndpointSubnetId
    vnetId: vnetId
    privateLinkServiceId: storage.id
    createPrivateDnsZone: createPrivateDnsZone
  }
}

var uploadShareName = 'upload${salt}'
var backendShareName = 'backend${salt}'
var mongoShareName = 'mongo${salt}'

var filePrivateEndpointName = 'ple-${salt}-st-file'
module filePrivateEndpoint 'privateEndpoint.bicep' = if (usePrivateLinks) {
  name: filePrivateEndpointName
  params: {
    tags: tags
    dnsZoneName: 'privatelink.file.${az.environment().suffixes.storage}'
    groupIds: [
      'file'
    ]
    location: location
    name: filePrivateEndpointName
    subnetId: privateEndpointSubnetId
    vnetId: vnetId
    privateLinkServiceId: storage.id
    createPrivateDnsZone: createPrivateDnsZone
  }
}


param workloadProfiles array = useWorkloadProfiles
  ? [
      {
        maximumCount: 2
        minimumCount: 0
        name: 'Dedicated'  // Changed to match standard naming
        workloadProfileType: 'D4'
      }
    ]
  : []

param containerAppEnvName string = 'env-${salt}'
resource containerAppEnv 'Microsoft.App/managedEnvironments@2024-03-01' = {
  name: containerAppEnvName
  tags: tags
  location: location
  properties: {
    vnetConfiguration: {
      internal: usePrivateLinks && !publicContainerApps
      infrastructureSubnetId: containerAppSubnetId
    }
    appLogsConfiguration: {
      destination: 'log-analytics'
      logAnalyticsConfiguration: {
        customerId: logAnalyticsWorkspace.properties.customerId
        sharedKey: logAnalyticsWorkspace.listKeys().primarySharedKey
      }
    }
    workloadProfiles: workloadProfiles
  }
  resource uploadEnvironmentStorage 'storages' = {
    name: uploadShareName
    properties: {
      azureFile: {
        accountName: storageAccountName
        shareName: uploadShareName
        accessMode: 'ReadWrite'
        accountKey: storage.listKeys().keys[0].value
      }
    }
  }
  resource backendEnvironmentStorage 'storages' = {
    name: backendShareName
    properties: {
      azureFile: {
        accountName: storageAccountName
        shareName: backendShareName
        accessMode: 'ReadWrite'
        accountKey: storage.listKeys().keys[0].value
      }
    }
  }
  resource mongoEnvironmentStorage 'storages' = {
    name: mongoShareName
    properties: {
      azureFile: {
        accountName: storageAccountName
        shareName: mongoShareName
        accessMode: 'ReadWrite'
        accountKey: storage.listKeys().keys[0].value
      }
    }
  }
  
}

// to be able to use properties as name, this is on a separate module
module containerAppPrivateDns 'containerAppPrivateDns.bicep' = if (usePrivateLinks && !publicContainerApps) {
  name: 'containerAppPrivateDns-${salt}-deployment'
  params: {
    tags: tags
    defaultDomain: containerAppEnv.properties.defaultDomain
    staticIp: containerAppEnv.properties.staticIp
    vnetId: vnetId
  }
}
var secrets = [
    {
      name: 'microsoft-provider-authentication-secret'
      value: enableOidcAuth ? oidcClientSecret : 'NO OIDC'
    }
]

var servicesUrlConfig = [for container in items(processedContainers): { 
  name: '${toUpper(replace(container.key, '-', '_'))}_URL'
  value: 'https://${container.key}'
}]

var credentialsEnv = [
  {
    name: 'AZURE_BLOB_STORAGE_ENDPOINT'
    value: storage.properties.primaryEndpoints.blob
  }
  {
    name: 'OTEL_RESOURCE_ATTRIBUTES'
    value: 'service.namespace=${resourceGroup().name},service.instance.id=${projectName}-${salt}'
  }
  {
    name: 'OTEL_SERVICE_NAME'
    value: projectName
  }
  {
    name: 'AZURE_CLIENT_ID' 
    value: applicationIdentityClientId
  }
  { name: 'MANAGED_IDENTITY_TENANT'
    value: subscription().tenantId
  }

  {
    name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
    value: applicationInsights.properties.ConnectionString
  }
  {
    name: 'LOG_LEVEL'
    value: 'INFO'
  }
  { 
    name: 'STORAGE_ACCOUNT_NAME'
    value: storageAccountName 
  }
  { 
    name: 'QUEUE_NAME'
    value: queueName 
  }
  {
    name: 'STORAGE_CONTAINER_NAME'
    value: blobContainerName
  }
  {
    name: 'APPLICATIONINSIGHTS_CONNECTION_STRING'
    value: applicationInsights.properties.ConnectionString
  }
  {
    name: 'USE_MANAGE_IDENTITY'
    value: useManagedIdentity ? 'true' : 'false'
  }
  {
    name: 'PORT'
    value: '8080'
  }
  {
      name: 'MANAGED_IDENTITY_CLIENT_ID'
      value: applicationIdentityClientId
    }
  {
      name: 'AZURE_TENANT_ID'
      value: azureTenantId
    }
]


resource containerApp 'Microsoft.App/containerApps@2024-03-01' = [
  for container in items(processedContainers): if (container.value.targetPort != null) {    
    name: container.key
    tags: union(tags, {
      'azd-service-name': container.key
    })
    location: location
    identity: {
      type: 'UserAssigned'
      userAssignedIdentities: {
        '${applicationIdentityId}': {}
      }
    }
    properties: {
      managedEnvironmentId: containerAppEnv.id
      workloadProfileName: useWorkloadProfiles ? 'Dedicated' : null  // Explicitly set the profile name
      configuration: {
        secrets: secrets
        registries: [
          {
            identity: applicationIdentityId
            server: containerRegistry.properties.loginServer
          }
        ]
        ingress: contains(container.value, 'ingress') && container.value.targetPort != null ? {          external: container.value.ingress.?external ?? false
          targetPort: container.value.targetPort
          corsPolicy: container.value.ingress.?corsPolicy != null ? {
            allowedOrigins: container.value.ingress.corsPolicy.?allowedOrigins ?? ['*']
            allowedMethods: container.value.ingress.corsPolicy.?allowedMethods ?? ['*']
            allowedHeaders: container.value.ingress.corsPolicy.?allowedHeaders ?? ['*']
            exposeHeaders: container.value.ingress.corsPolicy.?exposeHeaders ?? null
            maxAge: container.value.ingress.corsPolicy.?maxAge ?? 0
            allowCredentials: container.value.ingress.corsPolicy.?allowCredentials ?? true
          } : {
            allowedOrigins: ['*']
            allowedMethods: ['*']
            allowedHeaders: ['*']
            exposeHeaders: null
            maxAge: 0
            allowCredentials: true
          }
          traffic: [
            {
              latestRevision: true
              weight: 100
            }
          ]        } : null
      }
      template: {        scale: {
          minReplicas: container.value.scaling.?minReplicas ?? 1
          maxReplicas: container.value.scaling.?maxReplicas ?? 1
          rules: concat([
            {
              name: 'http-requests'
              http: {
                metadata: {
                  concurrentRequests: '10'
                }
              }
            }
          ], container.value.scaling.?rules ?? [])
        }
        containers: [
          {
            name: container.key
            image: empty(container.value.imageWithTag) ? defaultImage : container.value.imageWithTag
            probes: container.value.?probes ?? []
            env: union(servicesUrlConfig, credentialsEnv, container.value.?env ?? [], [
              {
                name: 'OTEL_RESOURCE_ATTRIBUTES'
                value: 'service.namespace=${resourceGroup().name},service.instance.id=${projectName}.${container.key}'
              }
              {
                name: 'OTEL_SERVICE_NAME'
                value: '${projectName}.${container.key}'
              }
              { 
                name:'REDIRECT_URI'
                value: 'https://${container.key}.${containerAppEnv.properties.defaultDomain}/redirect'
              }
            ])
            resources: {
              cpu: json(container.value.resources.?cpu ?? '1.0')
              memory: container.value.resources.?memory ?? '2Gi'
            }
            volumeMounts: contains(container.value, 'volumes') ? map(container.value.volumes, volume => {
              volumeName: volume.name
              mountPath: volume.mountPath
            }) : []
          }
        ]
        volumes: contains(container.value, 'volumes') ? map(container.value.volumes, volume => {
          name: volume.name
          storageType: volume.storageType
          storageName: volume.storageName
        }) : []
      }
    }
  }
]

// MongoDB Container App - conditional deployment based on configuration
var mongodbConfig = processedContainers.?mongodb ?? {
  imageWithTag: empty(mongodbImage) ? 'mongo:latest' : mongodbImage
  scaling: { minReplicas: 1, maxReplicas: 1 }
  resources: { cpu: '0.5', memory: '1Gi' }
  volumes: [
    {
      name: 'mongo-volume'
      storageType: 'AzureFile'
      storageName: mongoShareName
      mountPath: '/data/db'
    }
  ]
}

resource containerAppMongo 'Microsoft.App/containerApps@2024-03-01' = if (contains(processedContainers, 'mongodb')) {  
  name: 'mongodb'
  tags: union(tags, { 'azd-service-name': 'mongodb' })
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${applicationIdentityId}': {}
    }
  }
  properties: {
    managedEnvironmentId: containerAppEnv.id
    configuration: {
      registries: [
        {
          identity: applicationIdentityId
          server: containerRegistry.properties.loginServer
        }
      ]
    }
    template: {      scale: {
        minReplicas: mongodbConfig.scaling.?minReplicas ?? 1
        maxReplicas: mongodbConfig.scaling.?maxReplicas ?? 1
        rules: []
      }
      containers: [
        {
          name: 'mongodb'
          image: mongodbConfig.imageWithTag
          resources: {
            cpu: json(mongodbConfig.resources.?cpu ?? '0.5')
            memory: mongodbConfig.resources.?memory ?? '1Gi'
          }
          volumeMounts: [for volume in mongodbConfig.volumes: {
            volumeName: volume.name
            mountPath: volume.mountPath
          }]
        }
      ]
      volumes: [for volume in mongodbConfig.volumes: {
        name: volume.name
        storageType: volume.storageType
        storageName: volume.storageName
      }]
    }
  }
}

module authConfigsModule 'authConfigs.bicep' = if (enableOidcAuth) {
  name: 'authConfigsModule'
  params: {
    containers: processedContainers
    oidcIssuerUrl: oidcIssuerUrl
    oidcClientId: oidcClientId
    tokenStoreSasSecretName: 'token-store-sas'
  }
  dependsOn: [
    containerApp
  ]
}

param virtualMachineName string = 'vm-${salt}'
resource networkInterface 'Microsoft.Network/networkInterfaces@2022-07-01' = if (usePrivateLinks && deployJumphost) {
  name: '${virtualMachineName}-nic'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: resourceSubnetId
          }
          privateIPAllocationMethod: 'Dynamic'
        }
      }
    ]
  }
}

resource virtualMachine 'Microsoft.Compute/virtualMachines@2021-03-01' = if (usePrivateLinks && deployJumphost) {
  name: virtualMachineName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: defaultVmSize
    }
    storageProfile: {
      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Premium_LRS'
        }
      }
      imageReference: {
        publisher: 'microsoft-dsvm'
        offer: 'dsvm-win-2019'
        sku: 'server-2019'
        version: 'latest'
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: networkInterface.id
        }
      ]
    }
    osProfile: {
      computerName: virtualMachineName
      adminUsername: vmJumpboxUsername
      adminPassword: vmJumpboxPassword
      windowsConfiguration: {
        enableAutomaticUpdates: true
        provisionVMAgent: true
        patchSettings: {
          enableHotpatching: false
          patchMode: 'AutomaticByOS'
        }
      }
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
      }
    }
  }
  identity: {
    type: 'SystemAssigned'
  }
}
var aadLoginExtensionName = 'AADLoginForWindows'
resource virtualMachineName_aadLoginExtensionName 'Microsoft.Compute/virtualMachines/extensions@2021-11-01' = if (usePrivateLinks && deployJumphost) {
  parent: virtualMachine
  name: aadLoginExtensionName
  location: location
  properties: {
    publisher: 'Microsoft.Azure.ActiveDirectory'
    type: aadLoginExtensionName
    typeHandlerVersion: '1.0'
    autoUpgradeMinorVersion: true
  }
}

output APPLICATIONINSIGHTS_CONNECTION_STRING string = applicationInsights.properties.ConnectionString
output AZURE_CONTAINER_REGISTRY_ENDPOINT string = containerRegistry.properties.loginServer
output AZURE_STORAGE_ACCOUNT string = storageAccountName
output LOG_LEVEL string = 'INFO'
output STORAGE_ACCOUNT_NAME string = storageAccountName
output STORAGE_CONTAINER_NAME string = blobContainerName
output QUEUE_NAME string = queueName
output DEV_QUEUE_NAME string = devQueueName

