import * as shared from '../../configuration/shared.conf.bicep'
import * as type from '../../configuration/shared.type.bicep'

metadata name = 'ALZ Bicep - Spoke Networking module'
metadata description = 'module used to create a spoke virtual network, including virtual network, subnets, NSGs and route tables'
metadata version = '2.2.0'
metadata author = 'Insight APAC Platform Engineering'

@description('Optional. Location for all resources.')
param location string = resourceGroup().location

@description('Optional. Tags of the resource.')
param tags type.tagsType

@description('Optional. Configuration for Azure Virtual Network.')
param virtualNetworkConfiguration type.virtualNetworkType?

@description('Optional. Network Security Group Token.')
param nsgPrefix string = ''

@description('Optional. User Defined Route Token.')
param udrPrefix string = ''

@description('Optional. Virtual Network Token.')
param vntPrefix string = ''

@description('Optional. Set Parameter to true to Opt-out of deployment telemetry.')
param telemetryOptOut bool = false

// IPAM Variables - the virtual network can be allocated address space either from a static
// CIDR (addressPrefix) or from an Azure IPAM pool (ipamPoolResourceId + ipamPoolNumberOfIpAddresses).
var ipamPoolResourceId = virtualNetworkConfiguration.?ipamPoolResourceId ?? ''
var ipamEnabled = !empty(ipamPoolResourceId) && !empty(virtualNetworkConfiguration.?ipamPoolNumberOfIpAddresses)

var vnetSubnets = virtualNetworkConfiguration.?subnets ?? []
var subnetMap = map(range(0, length(vnetSubnets)), i => {
  name: vnetSubnets[i].name
  addressPrefix: vnetSubnets[i].?addressPrefix ?? ''
  addressPrefixes: vnetSubnets[i].?addressPrefixes ?? []
  ipamPoolPrefixAllocations: (ipamEnabled && !empty(vnetSubnets[i].?ipamPoolNumberOfIpAddresses ?? ''))
    ? [
        {
          pool: { id: ipamPoolResourceId }
          numberOfIpAddresses: vnetSubnets[i].?ipamPoolNumberOfIpAddresses
        }
      ]
    : []
  delegation: vnetSubnets[i].?delegation ?? ''
  routes: vnetSubnets[i].?routes ?? []
  privateEndpointNetworkPolicies: vnetSubnets[i].?privateEndpointNetworkPolicies ?? 'Disabled'
  privateLinkServiceNetworkPolicies: vnetSubnets[i].?privateLinkServiceNetworkPolicies ?? 'Disabled'
  serviceEndpoints: vnetSubnets[i].?serviceEndpoints ?? []
  serviceEndpointPolicies: vnetSubnets[i].?serviceEndpointPolicies ?? []
  securityRules: vnetSubnets[i].?securityRules ?? []
  defaultOutboundAccess: vnetSubnets[i].?defaultOutboundAccess ?? false
})

var subnetProperties = [
  for subnet in subnetMap: {
    name: subnet.name
    properties: union(
      !empty(subnet.ipamPoolPrefixAllocations)
        ? {
            ipamPoolPrefixAllocations: subnet.ipamPoolPrefixAllocations
          }
        : !empty(subnet.addressPrefix)
            ? {
                addressPrefix: subnet.addressPrefix
              }
            : {
                addressPrefixes: subnet.addressPrefixes
              },
      {
        delegations: !empty(subnet.delegation)
          ? [
              {
                name: subnet.delegation
                properties: { serviceName: subnet.delegation }
              }
            ]
          : []
        networkSecurityGroup: {
          id: resourceId('Microsoft.Network/networkSecurityGroups', '${nsgPrefix}${subnet.name}')
        }
        routeTable: !empty(virtualNetworkConfiguration.?nextHopIpAddress)
          ? {
              id: resourceId('Microsoft.Network/routeTables', '${udrPrefix}${subnet.name}')
            }
          : null
        privateEndpointNetworkPolicies: subnet.privateEndpointNetworkPolicies
        privateLinkServiceNetworkPolicies: subnet.privateLinkServiceNetworkPolicies
        serviceEndpoints: !empty(subnet.serviceEndpoints)
          ? map(subnet.serviceEndpoints, endpoint => { service: endpoint })
          : []
        serviceEndpointPolicies: subnet.serviceEndpointPolicies
        defaultOutboundAccess: subnet.defaultOutboundAccess
      }
    )
  }
]

@description('Resource: Virtual Network - supports both CIDR and IPAM address allocation modes')
resource virtualNetwork 'Microsoft.Network/virtualNetworks@2024-10-01' = {
  dependsOn: [
    networkSecurityGroup
    routeTable
  ]
  name: virtualNetworkConfiguration.?name ?? '${vntPrefix}01'
  location: location
  tags: tags
  properties: {
    addressSpace: ipamEnabled
      ? {
          ipamPoolPrefixAllocations: [
            {
              pool: { id: virtualNetworkConfiguration.?ipamPoolResourceId! } // access from parameter to satisfy linter; non-null is safe inside the ipamEnabled branch
              numberOfIpAddresses: virtualNetworkConfiguration.?ipamPoolNumberOfIpAddresses ?? ''
            }
          ]
        }
      : {
          addressPrefixes: [
            virtualNetworkConfiguration.?addressPrefix ?? ''
          ]
        }
    ddosProtectionPlan: !empty(virtualNetworkConfiguration.?ddosProtectionPlanId)
      ? { id: virtualNetworkConfiguration.?ddosProtectionPlanId }
      : null
    dhcpOptions: virtualNetworkConfiguration.?dnsServerIps != null
      ? { dnsServers: virtualNetworkConfiguration.?dnsServerIps }
      : null
    enableDdosProtection: !empty(virtualNetworkConfiguration.?ddosProtectionPlanId)
    subnets: subnetProperties
  }
}

@description('Module: Route Table - https://github.com/Azure/bicep-registry-modules/tree/main/avm/res/network/route-table')
module routeTable 'br/public:avm/res/network/route-table:0.5.0' = [
  for (subnet, i) in vnetSubnets: if (!empty(virtualNetworkConfiguration.?nextHopIpAddress)) {
    name: 'routeTable-${i}'
    params: {
      enableTelemetry: !telemetryOptOut
      name: '${udrPrefix}${subnet.name}'
      location: location
      tags: tags
      routes: concat(shared.routes, subnet.?routes ?? [])
      disableBgpRoutePropagation: virtualNetworkConfiguration.?disableBgpRoutePropagation ?? true
    }
  }
]

@description('Module: Network Security Group - https://github.com/Azure/bicep-registry-modules/tree/main/avm/res/network/network-security-group')
module networkSecurityGroup 'br/public:avm/res/network/network-security-group:0.5.3' = [
  for (subnet, i) in vnetSubnets: {
    name: 'networkSecurityGroup-${i}'
    params: {
      enableTelemetry: !telemetryOptOut
      name: '${nsgPrefix}${subnet.name}'
      location: location
      tags: tags
      securityRules: concat(shared.sharedNSGrulesInbound, shared.sharedNSGrulesOutbound, subnet.?securityRules ?? [])
    }
  }
]

// Outputs
output virtualNetworkName string = virtualNetwork.name
output virtualNetworkId string = virtualNetwork.id
output subnetsArray array = [for (subnet, i) in vnetSubnets: subnet.name]
