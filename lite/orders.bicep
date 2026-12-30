param location string = resourceGroup().location

@minLength(1)
@maxLength(80)
param workflowName string = 'sre-lite-orders'

@allowed([
  'v1'
  'v2'
])
param feedVersion string = 'v1'

var feeds = {
  v1: { quantity: 3 }
  v2: { quantity: 'three' }
}

resource orders 'Microsoft.Logic/workflows@2019-05-01' = {
  name: workflowName
  location: location
  properties: {
    state: 'Enabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      contentVersion: '1.0.0.0'
      triggers: {
        Every_minute: {
          type: 'Recurrence'
          recurrence: {
            frequency: 'Minute'
            interval: 1
          }
        }
      }
      actions: {
        Read_order: {
          type: 'Compose'
          inputs: feeds[feedVersion]
          runAfter: {}
        }
        Validate_order: {
          type: 'ParseJson'
          inputs: {
            content: '@outputs(\'Read_order\')'
            schema: {
              type: 'object'
              required: ['quantity']
              properties: {
                quantity: { type: 'integer' }
              }
            }
          }
          runAfter: {
            Read_order: ['Succeeded']
          }
        }
      }
      outputs: {}
    }
  }
}

output workflowId string = orders.id
