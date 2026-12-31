param prefix string
param connectAzureMonitor bool = false

var location = 'swedencentral'
var suffix = take(uniqueString(resourceGroup().id), 8)
var name = '${prefix}-${suffix}'
var roles = [
  'acdd72a7-3385-48ef-bd42-f606fba81ae7' // Reader
  '43d0d8ad-25c7-4714-9337-8ba259a9fe05' // Monitoring Reader
  '73c42c96-874c-492b-b04d-ab87d138a893' // Log Analytics Reader
]
var admin = 'e79298df-d852-4c6d-84f9-5d13249d1e55'

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: 'logs-${name}'
  location: location
  properties: {
    sku: { name: 'PerGB2018' }
    retentionInDays: 30
  }
}

resource insights 'Microsoft.Insights/components@2020-02-02' = {
  name: 'appinsights-${name}'
  location: location
  kind: 'web'
  properties: {
    Application_Type: 'web'
    WorkspaceResourceId: workspace.id
  }
}

resource identity 'Microsoft.ManagedIdentity/userAssignedIdentities@2024-11-30' = {
  name: 'id-${name}'
  location: location
  properties: { isolationScope: 'Regional' }
}

resource access 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for role in roles: {
  name: guid(resourceGroup().id, identity.id, role)
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', role)
    principalId: identity.properties.principalId
    principalType: 'ServicePrincipal'
  }
}]

resource agent 'Microsoft.App/agents@2025-05-01-preview' = {
  name: name
  location: location
  tags: {
    'hidden-link: /app-insights-resource-id': insights.id
  }
  identity: {
    type: 'SystemAssigned, UserAssigned'
    userAssignedIdentities: { '${identity.id}': {} }
  }
  properties: {
    actionConfiguration: {
      accessLevel: 'Low'
      mode: 'Review'
      identity: identity.id
    }
    knowledgeGraphConfiguration: {
      identity: identity.id
      managedResources: [resourceGroup().id]
    }
    logConfiguration: {
      applicationInsightsConfiguration: {
        appId: insights.properties.AppId
        connectionString: insights.properties.ConnectionString
      }
    }
    defaultModel: {
      provider: 'MicrosoftFoundry'
      name: 'Automatic'
    }
    monthlyAgentUnitLimit: 1000
    upgradeChannel: 'Preview'
    ...(connectAzureMonitor ? {
      incidentManagementConfiguration: {
        type: 'AzMonitor'
        connectionName: 'azmonitor'
      }
    } : {})
  }
  dependsOn: [access]
}

resource systemAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = [for role in roles: {
  name: guid(resourceGroup().id, agent.id, role)
  properties: {
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', role)
    principalId: agent.identity.principalId
    principalType: 'ServicePrincipal'
  }
}]

resource operator 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  scope: agent
  name: guid(agent.id, deployer().objectId, admin)
  properties: {
    principalId: deployer().objectId
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', admin)
  }
}

resource telemetry 'Microsoft.App/agents/connectors@2025-05-01-preview' = {
  parent: agent
  name: 'app-insights'
  properties: {
    identity: 'system'
    dataConnectorType: 'AppInsights'
    dataSource: insights.id
    extendedProperties: {
      armResourceId: insights.id
      appId: insights.properties.AppId
      resource: { name: insights.name }
    }
  }
  dependsOn: [systemAccess]
}

resource logs 'Microsoft.App/agents/connectors@2025-05-01-preview' = {
  parent: agent
  name: 'log-analytics'
  properties: {
    identity: 'system'
    dataConnectorType: 'LogAnalytics'
    dataSource: workspace.id
    extendedProperties: {
      armResourceId: workspace.id
      resource: { name: workspace.name }
    }
  }
  dependsOn: [telemetry]
}

module scannerAccess 'monitor-access.bicep' = if (connectAzureMonitor) {
  scope: subscription()
  name: 'sre-monitor-${uniqueString(agent.id, resourceGroup().location)}'
  params: {
    connectorPrincipalId: agent.identity.principalId
  }
}

resource monitor 'Microsoft.App/agents/connectors@2025-05-01-preview' = if (connectAzureMonitor) {
  parent: agent
  name: 'azure-monitor'
  properties: {
    identity: 'system'
    dataConnectorType: 'AzureMonitor'
    dataSource: subscription().id
    extendedProperties: {
      armResourceId: subscription().id
      lookbackDays: 7
    }
  }
  dependsOn: [logs, scannerAccess]
}

output portalUrl string = 'https://sre.azure.com/#/agent${agent.id}'
