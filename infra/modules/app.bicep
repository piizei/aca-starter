param buildId string = 'local'

param projectName string = 'river'
// Create a short, unique suffix, that will be unique to each resource group
param salt string = substring(uniqueString(subscription().id, environmentName), 0, 4)

param environmentName string

// Container definitions injected from parent module
@description('Container configuration object loaded from containers-config.json')
param containersConfig object

@description('Routing configuration object loaded from routing-config.json')  
param routingConfig object = {}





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

// Create processed containers object
// Dynamically build containerApps directly from JSON definition
var rawApps = !empty(containersConfig) && contains(containersConfig, 'containerApps')
  ? containersConfig.containerApps
  : {}

// Extract defaults from containers config
var configDefaults = !empty(containersConfig) && contains(containersConfig, 'defaults')
  ? containersConfig.defaults
  : {}

var defaultApp = {
  image: defaultImage
  targetPort: 8080
  ingress: union(
    { external: false, allowInsecure: false, targetPort: 8080 },
    configDefaults.?ingress ?? {}
  )
  scaling: union(
    { minReplicas: 1, maxReplicas: 1, rules: [] },
    configDefaults.?scaling ?? {}
  )
  resources: union(
    { cpu: '1.0', memory: '2Gi' },
    configDefaults.?resources ?? {}
  )
  probes: configDefaults.?probes ?? []
  env: configDefaults.?env ?? []
  volumes: []
}

param acrName string = 'acr${salt}'

var blobContainerName = 'blob${salt}'
var enableOidcAuth = false // !empty(oidcIssuerUrl) && !empty(oidcClientId) && !empty(oidcClientSecret)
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

// Extract unique storage names from containers that have volumes
// Only MongoDB has volumes in the current configuration
var uniqueStorageNames = ['mongo-share']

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
}

resource blobService 'Microsoft.Storage/storageAccounts/blobServices@2023-01-01' = {
  parent: storage
  name: 'default'
}

resource blobContainer 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-01-01' = {
  parent: blobService
  name: blobContainerName
  properties: {}
}

resource tokenStoreContainer 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-01-01' = {
  parent: blobService
  name: 'tokenstore'
  properties: {}
}

resource queueServices 'Microsoft.Storage/storageAccounts/queueServices@2023-01-01' = {
  parent: storage
  name: 'default'
}

resource fileServices 'Microsoft.Storage/storageAccounts/fileServices@2023-01-01' = {
  parent: storage
  name: 'default'
}

// Create Azure File Shares for any declared volumes
resource fileShares 'Microsoft.Storage/storageAccounts/fileServices/shares@2023-01-01' = [for storageName in uniqueStorageNames: {
  parent: fileServices
  name: storageName
  properties: {
    accessTier: 'TransactionOptimized'
    shareQuota: 5120 // 5TB default quota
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

// Dynamically derive file shares from JSON volumes - gather all defined volume objects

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
resource containerAppEnv 'Microsoft.App/managedEnvironments@2024-10-02-preview' = {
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
}

// Dynamically create AzureFile shares for each defined volume
resource environmentStorage 'Microsoft.App/managedEnvironments/storages@2024-10-02-preview' = [for storageName in uniqueStorageNames: if (length(uniqueStorageNames) > 0) {
  parent: containerAppEnv
  name: storageName
  properties: {
    azureFile: {
      accountName: storageAccountName
      shareName: storageName
      accessMode: 'ReadWrite'
      accountKey: storage.listKeys().keys[0].value
    }
  }
  dependsOn: [
    fileShares
  ]
}]

// HTTP Routing Configuration - enables path-based routing to eliminate CORS issues
module httpRoutingModule 'httpRouting.bicep' = if (!empty(routingConfig) && contains(routingConfig, 'httpRouteConfig')) {
  name: 'httpRouting-${salt}-deployment'
  params: {
    containerAppEnvName: containerAppEnv.name
    routingConfig: routingConfig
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

var containerUrls = [
  for urlApp in items(rawApps): {    
     name: '${toUpper(replace(urlApp.key, '-', '_'))}_URL'
    value: 'https://${urlApp.key}'
  }
]



// Service URLs are now configured directly in each container's environment variables
// Convention: container name as env variable key, value = container-name + container-app-environment-fqdn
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
  {
    name: 'MANAGED_IDENTITY_TENANT'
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

resource containerApps 'Microsoft.App/containerApps@2024-10-02-preview' = [
  for (app, index) in items(rawApps): {
    name: app.key
    tags: union(tags, { 'azd-service-name': app.key })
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
        // Handle ingress - use entire default if not specified
        ingress: contains(app.value, 'ingress')
          ? union(defaultApp.ingress, app.value.ingress)
          : defaultApp.ingress
        registries: [
          {
            identity: applicationIdentityId
            server: containerRegistry.properties.loginServer
          }
        ]
        secrets: secrets
      }
      template: {
        // Handle scaling - use entire default if not specified
        scale: contains(app.value, 'scaling')
          ? {
              minReplicas: app.value.scaling.?minReplicas ?? defaultApp.scaling.minReplicas
              maxReplicas: app.value.scaling.?maxReplicas ?? defaultApp.scaling.maxReplicas
              rules: concat(
                defaultApp.scaling.rules,
                app.value.scaling.?rules ?? []
              )
            }
          : defaultApp.scaling

        containers: [
          {
            name: app.key
            // ---- SAFE IMAGE PICK ----
            image: contains(app.value, 'image') && app.value.image != ''
              ? app.value.image
              : defaultApp.image

            // Handle probes - use entire default if not specified
            probes: contains(app.value, 'probes')
              ? app.value.probes
              : defaultApp.probes

            // ---- ENVIRONMENT VARIABLES (merge defaults + per-app) ----
            env: concat(
              containerUrls,
              credentialsEnv,
              defaultApp.env,
              contains(app.value, 'env') ? app.value.env : [],
              [
                {
                  name: 'OTEL_SERVICE_NAME'
                  value: '${projectName}.${app.key}'
                }
              ]
            )

            // Handle resources - use entire default if not specified
            resources: contains(app.value, 'resources')
              ? {
                  cpu: contains(app.value.resources, 'cpu')
                    ? json(app.value.resources.cpu)
                    : json(defaultApp.resources.cpu)
                  memory: contains(app.value.resources, 'memory')
                    ? app.value.resources.memory
                    : defaultApp.resources.memory
                }
              : {
                  cpu: json(defaultApp.resources.cpu)
                  memory: defaultApp.resources.memory
                }

            volumeMounts: [ for vol in app.value.?volumes  ?? []: {
              volumeName: vol.name
              mountPath: vol.mountPath
            } ]
          }
        ]

        volumes: [ for vol in app.value.?volumes ?? []: union(
          {
            name: vol.name
            storageType: vol.storageType
            storageName: vol.storageName
          },
          contains(vol, 'mountOptions') ? { mountOptions: vol.mountOptions } : {}
        ) ]
      }
    }
    dependsOn: (length(app.value.?volumes ?? []) > 0) ? [
      environmentStorage
    ] : []
  }
]


module authConfigsModule 'authConfigs.bicep' = if (enableOidcAuth) {
  name: 'authConfigsModule'
  params: {
    containers: rawApps
    oidcIssuerUrl: oidcIssuerUrl
    oidcClientId: oidcClientId
    tokenStoreSasSecretName: 'token-store-sas'
  }
  dependsOn: [
    containerApps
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
