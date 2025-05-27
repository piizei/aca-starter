@description('Container Apps Environment name')
param containerAppEnvName string

@description('Routing configuration loaded from routing-config.json')
param routingConfig object

// HTTP Route Configuration for path-based routing
resource httpRouteConfig 'Microsoft.App/managedEnvironments/httpRouteConfigs@2024-10-02-preview' = {
  name: '${containerAppEnvName}/${routingConfig.httpRouteConfig.name}'
  properties: {
    rules: routingConfig.httpRouteConfig.rules
  }
}

output httpRouteConfigName string = httpRouteConfig.name
output httpRouteConfigId string = httpRouteConfig.id
