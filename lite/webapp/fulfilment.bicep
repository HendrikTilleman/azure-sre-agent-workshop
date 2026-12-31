param location string
param storageName string
param senderId string

resource storage 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: storageName
  location: location
  kind: 'StorageV2'
  sku: { name: 'Standard_LRS' }
  properties: {
    allowBlobPublicAccess: false
    allowSharedKeyAccess: false
    defaultToOAuthAuthentication: true
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
  }
}

resource queues 'Microsoft.Storage/storageAccounts/queueServices@2023-05-01' = {
  parent: storage
  name: 'default'
}
resource orders 'Microsoft.Storage/storageAccounts/queueServices/queues@2023-05-01' = {
  parent: queues
  name: 'orders'
  properties: {}
}
resource blobs 'Microsoft.Storage/storageAccounts/blobServices@2023-05-01' = {
  parent: storage
  name: 'default'
}
resource receipts 'Microsoft.Storage/storageAccounts/blobServices/containers@2023-05-01' = {
  parent: blobs
  name: 'dispatch'
  properties: { publicAccess: 'None' }
}

var messages = '${storage.properties.primaryEndpoints.queue}orders/messages'
var receiptUrl = '${storage.properties.primaryEndpoints.blob}dispatch/@{uriComponent(outputs(\'Read_order\'))}.json'
var auth = { type: 'ManagedServiceIdentity', audience: 'https://storage.azure.com/' }
var headers = {
  'x-ms-version': '2023-11-03'
  'x-ms-date': '@formatDateTime(utcNow(), \'R\')'
}
var http = {
  authentication: auth
  headers: headers
  retryPolicy: { type: 'none' }
}

resource worker 'Microsoft.Logic/workflows@2019-05-01' = {
  name: 'sre-dispatch-${storageName}'
  location: location
  identity: { type: 'SystemAssigned' }
  properties: {
    state: 'Disabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      contentVersion: '1.0.0.0'
      triggers: {
        Every_minute: {
          type: 'Recurrence'
          recurrence: { frequency: 'Minute', interval: 1 }
        }
      }
      actions: {
        Receive_order: {
          type: 'Http'
          inputs: union(http, {
            method: 'GET'
            uri: '${messages}?numofmessages=1&visibilitytimeout=120'
          })
          runAfter: {}
        }
        Read_order: {
          type: 'Compose'
          inputs: '@xpath(xml(body(\'Receive_order\')), \'string(/QueueMessagesList/QueueMessage/MessageText)\')'
          runAfter: { Receive_order: ['Succeeded'] }
        }
        Dispatch_enabled: {
          type: 'Compose'
          inputs: true
          runAfter: { Read_order: ['Succeeded'] }
        }
        Has_order: {
          type: 'If'
          expression: { not: { equals: ['@outputs(\'Read_order\')', ''] } }
          runAfter: { Dispatch_enabled: ['Succeeded'] }
          actions: {
            Check_dispatch: {
              type: 'If'
              expression: { equals: ['@outputs(\'Dispatch_enabled\')', true] }
              runAfter: {}
              else: {
                actions: {
                  Dispatch_paused: {
                    type: 'Terminate'
                    inputs: {
                      runStatus: 'Failed'
                      runError: { code: 'DispatchPaused', message: 'Dispatch paused. Order retained for redelivery.' }
                    }
                    runAfter: {}
                  }
                }
              }
              actions: {
                // A retry after a lost acknowledgement must not overwrite the original dispatch.
                Create_receipt: {
                  type: 'Http'
                  inputs: union(http, {
                    method: 'PUT'
                    uri: receiptUrl
                    headers: union(headers, {
                      'x-ms-blob-type': 'BlockBlob'
                      'If-None-Match': '*'
                      'Content-Type': 'application/json'
                    })
                    body: {
                      requestId: '@outputs(\'Read_order\')'
                      runId: '@workflow().run.name'
                      dispatchedUtc: '@utcNow()'
                      status: 'dispatched'
                    }
                  })
                  runAfter: {}
                }
                Read_receipt: {
                  type: 'Http'
                  inputs: union(http, { method: 'GET', uri: receiptUrl })
                  runAfter: { Create_receipt: ['Succeeded', 'Failed'] }
                }
                Verify_receipt: {
                  type: 'If'
                  expression: {
                    and: [
                      { equals: ['@body(\'Read_receipt\')?[\'requestId\']', '@outputs(\'Read_order\')'] }
                      { equals: ['@body(\'Read_receipt\')?[\'status\']', 'dispatched'] }
                    ]
                  }
                  runAfter: { Read_receipt: ['Succeeded'] }
                  actions: {
                    Acknowledge_order: {
                      type: 'Http'
                      inputs: union(http, {
                        method: 'DELETE'
                        uri: '${messages}/@{xpath(xml(body(\'Receive_order\')), \'string(/QueueMessagesList/QueueMessage/MessageId)\')}?popreceipt=@{uriComponent(xpath(xml(body(\'Receive_order\')), \'string(/QueueMessagesList/QueueMessage/PopReceipt)\'))}'
                      })
                      runAfter: {}
                    }
                  }
                  else: {
                    actions: {
                      Mismatched_receipt: {
                        type: 'Terminate'
                        inputs: { runStatus: 'Failed', runError: { code: 'ReceiptMismatch', message: 'Order not acknowledged.' } }
                        runAfter: {}
                      }
                    }
                  }
                }
              }
            }
          }
        }
      }
      outputs: {}
    }
  }
}

resource sender 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(orders.id, senderId, 'sender')
  scope: orders
  properties: {
    principalId: senderId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'c6a89b2d-59bc-44d0-9896-0f6e12d7b80a')
  }
}
resource processor 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(orders.id, worker.id, 'processor')
  scope: orders
  properties: {
    principalId: worker.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '8a0f0c08-91a1-4084-bc3d-661d67233fed')
  }
}
resource writer 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(receipts.id, worker.id, 'writer')
  scope: receipts
  properties: {
    principalId: worker.identity.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'ba92f5b4-2d11-453d-a403-e96b0029c9fe')
  }
}
resource alert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: '${worker.name}-failed'
  location: 'global'
  properties: {
    description: 'Parcel & Pine: a fulfilment run failed. Reconcile accepted IDs with receipts.'
    enabled: true
    severity: 2
    scopes: [worker.id]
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
output workflowId string = worker.id
output alertName string = alert.name
