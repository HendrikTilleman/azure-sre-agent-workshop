param location string = resourceGroup().location
param createAgent bool = false
@description('New agent only: connect Azure Monitor and grant Monitoring Contributor across the lab subscription. A response plan is still required.')
param connectAzureMonitor bool = false

@minLength(3)
@maxLength(12)
param agentPrefix string = 'sreorders'

module investigator 'agent.bicep' = if (createAgent) {
  name: 'sre-lite-agent'
  params: {
    prefix: agentPrefix
    connectAzureMonitor: connectAzureMonitor
  }
}

@minLength(1)
@maxLength(80)
param workflowName string = 'sre-lite-orders'

@minLength(1)
@maxLength(260)
param alertName string = 'sre-lite-orders-failed'

@minLength(1)
@maxLength(64)
param baselineDeploymentName string = 'orders-baseline'

module orders 'orders.bicep' = {
  name: baselineDeploymentName
  params: {
    workflowName: workflowName
    location: location
  }
}

resource alert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: alertName
  location: 'global'
  properties: {
    description: 'Order processing failed. Compare the latest run with the last successful run.'
    enabled: true
    severity: 2
    scopes: [orders.outputs.workflowId]
    evaluationFrequency: 'PT1M'
    windowSize: 'PT5M'
    autoMitigate: true
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          name: 'FailedRuns'
          criterionType: 'StaticThresholdCriterion'
          metricNamespace: 'Microsoft.Logic/workflows'
          metricName: 'RunsFailed'
          timeAggregation: 'Total'
          operator: 'GreaterThan'
          threshold: 0
        }
      ]
    }
    actions: []
  }
}

output workflowId string = orders.outputs.workflowId
output workflowName string = workflowName
output alertName string = alert.name
@description('Review reference only. Compare with the SRE Agent action card after diagnosis.')
output reviewCommand string = 'az resource update --ids "${orders.outputs.workflowId}" --api-version 2019-05-01 --set properties.definition.actions.Read_order.inputs.quantity=3 --output none'
output agentPortal string = createAgent ? investigator!.outputs.portalUrl : ''
output incidentSetup string = 'Before triggering failures: in SRE Agent > Incidents > Triggers & response plans, verify Azure Monitor connected and enable a Sev2 plan in Review mode with Title contains ${alert.name}.'
