param location string = resourceGroup().location
param createAgent bool = false
@description('New agent only: connect Azure Monitor and grant Monitoring Contributor across the lab subscription. A response plan is still required.')
param connectAzureMonitor bool = false
@description('Add billable Queue Storage, dispatch receipts, a disabled Consumption Logic App, an alert and scoped workload data roles. Requires role assignment rights.')
param enableFulfilment bool = false

var storageName = 'pp${uniqueString(resourceGroup().id, appName)}'
var queueUrl = 'https://${storageName}.queue.${environment().suffixes.storage}/orders'

@minLength(3)
@maxLength(12)
param agentPrefix string = 'srestore'

@description('App name prefix. A resource-group-specific suffix is added for DNS uniqueness.')
@minLength(3)
@maxLength(40)
param appName string = 'sre-checkout'

@minLength(3)
@maxLength(40)
param planName string = 'sre-checkout-plan'

@minLength(4)
@maxLength(40)
param logsName string = 'sre-checkout-logs'

@minLength(3)
@maxLength(64)
param alertName string = 'sre-checkout-5xx'

module investigator '../agent.bicep' = if (createAgent) {
  name: 'sre-lite-agent'
  params: {
    prefix: agentPrefix
    connectAzureMonitor: connectAzureMonitor
  }
}

resource plan 'Microsoft.Web/serverfarms@2023-12-01' = {
  name: planName
  location: location
  kind: 'linux'
  sku: {
    name: 'B1'
    tier: 'Basic'
    capacity: 1
  }
  properties: { reserved: true }
}

resource shop 'Microsoft.Web/sites@2023-12-01' = {
  name: '${appName}-${uniqueString(resourceGroup().id)}'
  location: location
  kind: 'app,linux'
  identity: {
    type: enableFulfilment ? 'SystemAssigned' : 'None'
  }
  tags: { workshop: 'sre-lite-checkout' }
  properties: {
    serverFarmId: plan.id
    httpsOnly: true
    publicNetworkAccess: 'Enabled'
    siteConfig: {
      linuxFxVersion: 'NODE|24-lts'
      appCommandLine: 'node server.js'
      alwaysOn: true
      ftpsState: 'Disabled'
      minTlsVersion: '1.2'
      healthCheckPath: '/health'
      appSettings: concat([
        {
          name: 'WEBSITE_RUN_FROM_PACKAGE'
          value: 'https://raw.githubusercontent.com/HendrikTilleman/azure-sre-agent-workshop/ec172a2169f480782ce845459a21efa178a77580/lite/webapp/checkout.zip'
        }
        {
          name: 'CHECKOUT_TIMEOUT_MS'
          value: '1200'
        }
      ], enableFulfilment ? [{ name: 'ORDER_QUEUE_URL', value: queueUrl }] : [])
    }
  }
}

resource workspace 'Microsoft.OperationalInsights/workspaces@2023-09-01' = {
  name: logsName
  location: location
  properties: {
    sku: { name: 'PerGB2018' }
    retentionInDays: 30
  }
}

resource diagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  scope: shop
  name: 'checkout-requests'
  properties: {
    workspaceId: workspace.id
    logAnalyticsDestinationType: 'Dedicated'
    logs: [
      { category: 'AppServiceConsoleLogs', enabled: true }
      { category: 'AppServiceHTTPLogs', enabled: true }
    ]
  }
}

resource alert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: alertName
  location: 'global'
  properties: {
    description: 'Checkout lab: at least three HTTP 5xx responses within five minutes.'
    enabled: true
    severity: 2
    scopes: [shop.id]
    evaluationFrequency: 'PT1M'
    windowSize: 'PT5M'
    autoMitigate: true
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          name: 'CheckoutErrors'
          criterionType: 'StaticThresholdCriterion'
          metricNamespace: 'Microsoft.Web/sites'
          metricName: 'Http5xx'
          timeAggregation: 'Total'
          operator: 'GreaterThanOrEqual'
          threshold: 3
        }
      ]
    }
    actions: []
  }
}

module fulfilment 'fulfilment.bicep' = if (enableFulfilment) {
  name: 'parcel-fulfilment'
  params: {
    location: location
    storageName: storageName
    senderId: shop.identity.principalId
  }
}

output workflowId string = enableFulfilment ? fulfilment!.outputs.workflowId : ''
output fulfilmentAlert string = enableFulfilment ? fulfilment!.outputs.alertName : ''
output fulfilmentStorage string = enableFulfilment ? storageName : ''
output webAppId string = shop.id
output appUrl string = 'https://${shop.properties.defaultHostName}'
output logsWorkspaceId string = workspace.id
output alertRuleName string = alert.name
output reviewCommand string = 'az webapp config appsettings set --ids "${shop.id}" --settings CHECKOUT_TIMEOUT_MS=1200 --output none'
output agentPortal string = createAgent ? investigator!.outputs.portalUrl : ''
output incidentSetup string = 'Before triggering failures: in SRE Agent > Incidents > Triggers & response plans, verify Azure Monitor connected and enable a Sev2 plan in Review mode with Title contains ${alert.name}.'
