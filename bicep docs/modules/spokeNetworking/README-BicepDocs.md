# ALZ Bicep - Spoke Networking module

## Description

Deploy the Spoke Networking Module for Azure Landing Zones

## Usage

Here is a basic example of how to use this Bicep module:

```bicep
module reference_name 'path_to_module | container_registry_reference' = {
  name: 'deployment_name'
  params: {
    // Required parameters
    nsgId:
    virtualNetworkConfiguration:
    vntId:

    // Optional parameters
    hubVirtualNetworkResourceId: ''
    location: '[resourceGroup().location]'
    tags: {}
    udrId: ''
  }
}
```

> Note: In the default values, strings enclosed in square brackets (e.g. '[resourceGroup().location]' or '[__bicep.function_name(args...)']) represent function calls or references.

## Modules

| Symbolic Name | Source | Description |
| --- | --- | --- |
| networkSecurityGroup | br/public:avm/res/network/network-security-group:0.5.4 | Module: Network Security Group - https://github.com/Azure/bicep-registry-modules/tree/main/avm/res/network/network-security-group |
| routeTable | br/public:avm/res/network/route-table:0.5.0 | Module: Route Table - https://github.com/Azure/bicep-registry-modules/tree/main/avm/res/network/route-table |
| virtualNetwork | br/public:avm/res/network/virtual-network:0.10.2 | Module: Virtual Network - https://github.com/Azure/bicep-registry-modules/tree/main/avm/res/network/virtual-network |

## Parameters

| Name | Status | Type | Description | Default |
| --- | --- | --- | --- | --- |
| hubVirtualNetworkResourceId | Optional | string | Optional. The Resource ID of the remote virtual network or virtual hub that will be used. | "" |
| location | Optional | string | Optional. Location for all resources. | "[resourceGroup().location]" |
| nsgId | Required | string | Required. Network Security Group Id. |  |
| tags | Optional | object | Optional. Tags of the resource. | {} |
| udrId | Optional | string | Optional. User Defined Route Id. | "" |
| virtualNetworkConfiguration | Required | virtualNetworkType (uddt) | Required. Configuration for Azure Virtual Network. |  |
| vntId | Required | string | Required. Virtual Network Id. |  |

## User Defined Data Types (UDDTs)

| Name | Type | Description | Properties |
| --- | --- | --- | --- |
| _1.ipamPoolPrefixAllocationType | object | The type for an IPAM pool prefix allocation on a subnet. | [View Properties](#_1.ipampoolprefixallocationtype) |
| _1.peeringType | object | The type for virtual network peering configuration (Hub and Spoke). | [View Properties](#_1.peeringtype) |
| _1.routeType | object[] | The type for Route Table routes. |  |
| _1.securityRulesType | object[] | The type for NSG security Rules. |  |
| _1.subnetType | object[] | The type for subnets within a virtual network. |  |
| virtualNetworkType | object | The type for Azure Virtual Network configuration. | [View Properties](#virtualnetworktype) |

### _1.ipamPoolPrefixAllocationType

| Name | Type | Description |
| --- | --- | --- |
| numberOfIpAddresses | string | Required. Number of IP addresses to allocate from the pool. |
| pool | object | Required. The IPAM pool to allocate the subnet address space from. |

### _1.peeringType

| Name | Type | Description |
| --- | --- | --- |
| allowForwardedTraffic | bool | Optional. Whether the forwarded traffic from the VMs in the local virtual network will be allowed/disallowed in remote virtual network. Default is true. |
| allowGatewayTransit | bool | Optional. If gateway links can be used in remote virtual networking to link to this virtual network. Default is false. |
| allowVirtualNetworkAccess | bool | Optional. Whether the VMs in the local virtual network space would be able to access the VMs in remote virtual network space. Default is true. |
| doNotVerifyRemoteGateways | bool | Optional. Do not verify the provisioning state of the remote gateway. Default is true. |
| name | string | Optional. The Name of VNET Peering resource. If not provided, default value will be peer-localVnetName-remoteVnetName. |
| remotePeeringAllowForwardedTraffic | bool | Optional. Whether the forwarded traffic from the VMs in the local virtual network will be allowed/disallowed in remote virtual network. Default is true. |
| remotePeeringAllowGatewayTransit | bool | Optional. If gateway links can be used in remote virtual networking to link to this virtual network. Default is false. |
| remotePeeringAllowVirtualNetworkAccess | bool | Optional. Whether the VMs in the local virtual network space would be able to access the VMs in remote virtual network space. Default is true. |
| remotePeeringDoNotVerifyRemoteGateways | bool | Optional. Do not verify the provisioning state of the remote gateway. Default is true. |
| remotePeeringEnabled | bool | Optional. Deploy the outbound and the inbound peering. |
| remotePeeringName | string | Optional. The name of the VNET Peering resource in the remove Virtual Network. If not provided, default value will be peer-remoteVnetName-localVnetName. |
| remotePeeringUseRemoteGateways | bool | Optional. If remote gateways can be used on this virtual network. If the flag is set to true, and allowGatewayTransit on remote peering is also true, virtual network will use gateways of remote virtual network for transit. Only one peering can have this flag set to true. This flag cannot be set if virtual network already has a gateway. Default is false. |
| useRemoteGateways | bool | Optional. If remote gateways can be used on this virtual network. If the flag is set to true, and allowGatewayTransit on remote peering is also true, virtual network will use gateways of remote virtual network for transit. Only one peering can have this flag set to true. This flag cannot be set if virtual network already has a gateway. Default is false. |

### virtualNetworkType

| Name | Type | Description |
| --- | --- | --- |
| addressPrefixes | array | Required. The address prefix of the virtual network to create. Provide a CIDR block (for example `10.0.0.0/16`), or the resource ID of an IPAM pool to allocate the address space from IPAM. |
| ddosProtectionPlanId | string | Optional. The DDoS protection plan ID to associate with the virtual network. |
| disableBgpRoutePropagation | bool | Optional. A value indicating whether this route overrides overlapping BGP routes regardless of LPM. |
| dnsServerIps | string[] | Optional. The DNS servers to associate with the virtual network. |
| enabled | bool | Optional. Whether to create an associated virtual network. Defaults to 'true'. |
| ipamPoolNumberOfIpAddresses | string | Optional. Number of IP addresses to allocate from the pool. Only used when `addressPrefixes` is set to the resource ID of an IPAM pool. |
| name | string | Optional. The name of the virtual network to create. |
| peerings | _1.peeringType[] (uddt) | Optional. Virtual Network Peering configurations. |
| subnets | _1.subnetType (uddt) | Optional. The subnet type. |

## Variables

| Name | Description |
| --- | --- |
| addressPrefix |  |
| hubVirtualNetworkName |  |
| hubVirtualNetworkResourceIdSegments |  |
| isIpamPool |  |
| sharedNSGrulesInbound |  |
| sharedNSGrulesOutbound |  |
| sharedRoutes |  |
| vNetAddressSpace |  |

## Outputs

| Name | Type | Description |
| --- | --- | --- |
| networkSecurityGroup | array | An array of Network Security Groups. |
| routeTable | array | An array of Route Tables. |
| subnetNames | array | The names of the deployed subnets. |
| virtualNetworkId | string | The Virtual Network Resource Id. |
| virtualNetworkName | string | The Virtual Network Name. |
