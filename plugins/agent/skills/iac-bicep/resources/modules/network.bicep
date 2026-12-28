@description('Name of the virtual network.')
param name string

@description('Name of the network security group of the subnets.')
param nsgName string

@description('Region of the network.')
param location string

@description('Address space of the virtual network.')
param addressPrefix string

@description('Subnets of the virtual network.')
param subnets { name: string, addressPrefix: string }[]

resource nsg 'Microsoft.Network/networkSecurityGroups@2024-07-01' = {
  name: nsgName
  location: location
}

// Subnets are declared inline, so that a redeployment does not remove them.
resource vnet 'Microsoft.Network/virtualNetworks@2024-07-01' = {
  name: name
  location: location
  properties: {
    addressSpace: { addressPrefixes: [addressPrefix] }
    subnets: [
      for subnet in subnets: {
        name: subnet.name
        properties: {
          addressPrefix: subnet.addressPrefix
          networkSecurityGroup: { id: nsg.id }
        }
      }
    ]
  }
}

output id string = vnet.id
output subnetIds string[] = [
  for subnet in subnets: resourceId('Microsoft.Network/virtualNetworks/subnets', name, subnet.name)
]
