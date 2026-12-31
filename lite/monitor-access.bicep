targetScope = 'subscription'

param connectorPrincipalId string

var monitoringContributor = '749f88d5-cbae-40b8-bcfc-e573ddc772fa'

resource scannerAccess 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(subscription().id, connectorPrincipalId, monitoringContributor)
  properties: {
    principalId: connectorPrincipalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', monitoringContributor)
  }
}
