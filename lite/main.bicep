module orders 'orders.bicep' = {
  name: 'orders-baseline'
}

resource alert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: 'sre-lite-orders-failed'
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
output alertName string = alert.name
