@description('Existing OpenSSH public key for labadmin. Never enter a private key. No inbound SSH rule is created.')
@minLength(40)
param sshPublicKey string

@description('Choose a supported Ubuntu x64 size in the lab region.')
param vmSize string = 'Standard_B2ats_v2'

@description('Also used as the Linux hostname. Use letters, numbers and hyphens.')
@minLength(1)
@maxLength(64)
param vmName string = 'sre-orders-vm'

@minLength(1)
@maxLength(80)
param osDiskName string = 'sre-orders-vm-osdisk'

@minLength(2)
@maxLength(64)
param vnetName string = 'sre-orders-vm-vnet'

@minLength(1)
@maxLength(80)
param subnetName string = 'worker'

@minLength(1)
@maxLength(80)
param nsgName string = 'sre-orders-vm-nsg'

@minLength(1)
@maxLength(80)
param inboundRuleName string = 'DenyInbound'

@minLength(1)
@maxLength(80)
param publicIpName string = 'sre-orders-vm-outbound'

@minLength(1)
@maxLength(80)
param nicName string = 'sre-orders-vm-nic'

@minLength(1)
@maxLength(80)
param ipConfigurationName string = 'primary'

param location string = resourceGroup().location
param createAgent bool = false

@minLength(3)
@maxLength(12)
param agentPrefix string = 'sreworker'

module investigator '../agent.bicep' = if (createAgent) {
  name: 'sre-lite-agent'
  params: { prefix: agentPrefix }
}

resource network 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: { addressPrefixes: ['10.37.0.0/24'] }
    subnets: [
      {
        name: subnetName
        properties: { addressPrefix: '10.37.0.0/26' }
      }
    ]
  }
}

resource firewall 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: nsgName
  location: location
  properties: {
    securityRules: [
      {
        name: inboundRuleName
        properties: {
          priority: 100
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

resource outbound 'Microsoft.Network/publicIPAddresses@2024-05-01' = {
  name: publicIpName
  location: location
  sku: { name: 'Standard' }
  properties: { publicIPAllocationMethod: 'Static' }
}

resource nic 'Microsoft.Network/networkInterfaces@2024-05-01' = {
  name: nicName
  location: location
  properties: {
    networkSecurityGroup: { id: firewall.id }
    ipConfigurations: [
      {
        name: ipConfigurationName
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: { id: '${network.id}/subnets/${subnetName}' }
          publicIPAddress: { id: outbound.id }
        }
      }
    ]
  }
  dependsOn: [network]
}

resource vm 'Microsoft.Compute/virtualMachines@2024-07-01' = {
  name: vmName
  location: location
  properties: {
    hardwareProfile: { vmSize: vmSize }
    networkProfile: {
      networkInterfaces: [{ id: nic.id }]
    }
    storageProfile: {
      imageReference: {
        publisher: 'Canonical'
        offer: '0001-com-ubuntu-server-jammy'
        sku: '22_04-lts-gen2'
        version: 'latest'
      }
      osDisk: {
        name: osDiskName
        createOption: 'FromImage'
        managedDisk: { storageAccountType: 'StandardSSD_LRS' }
      }
    }
    osProfile: {
      computerName: vmName
      adminUsername: 'labadmin'
      customData: loadFileAsBase64('bootstrap.sh')
      linuxConfiguration: {
        disablePasswordAuthentication: true
        provisionVMAgent: true
        ssh: {
          publicKeys: [
            {
              path: '/home/labadmin/.ssh/authorized_keys'
              keyData: sshPublicKey
            }
          ]
        }
      }
    }
  }
}

output vmId string = vm.id
output vmName string = vmName
output agentPortal string = createAgent ? investigator!.outputs.portalUrl : ''
