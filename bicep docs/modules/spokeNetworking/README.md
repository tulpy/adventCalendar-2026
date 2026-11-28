# ALZ Bicep - Spoke Networking module

Deploy the Spoke Networking Module for Azure Landing Zones

## Navigation

- [Resource Types](#resource-types)
- [Parameters](#parameters)
- [Outputs](#outputs)
- [Cross-referenced Modules](#cross-referenced-modules)

## Resource Types

_No resources are declared in this module._

## Parameters

| Name | Type | Required | Description |
| :-- | :-- | :-- | :-- |
| `hubVirtualNetworkResourceId` | `string` | No | Optional. The Resource ID of the remote virtual network or virtual hub that will be used. |
| `location` | `string` | No | Optional. Location for all resources. |
| `nsgId` | `string` | Yes | Required. Network Security Group Id. |
| `tags` | `object` | No | Optional. Tags of the resource. |
| `udrId` | `string` | No | Optional. User Defined Route Id. |
| `virtualNetworkConfiguration` | `object` | Yes | Required. Configuration for Azure Virtual Network. |
| `vntId` | `string` | Yes | Required. Virtual Network Id. |

### `hubVirtualNetworkResourceId`

- Default value: `''`

### `location`

- Default value: `resourceGroup().location`

### `tags`

- Default value: `{}`

- Properties:
  - `>Any_other_property<` (`any`)

### `udrId`

- Default value: `''`

### `virtualNetworkConfiguration`

- Properties:
  - `addressPrefixes` (`array`), required: Required. The address prefix of the virtual network to create. Provide a CIDR block (for example `10.0.0.0/16`), or the resource ID of an IPAM pool to allocate the address space from IPAM.
  - `ddosProtectionPlanId` (`string`): Optional. The DDoS protection plan ID to associate with the virtual network.
  - `disableBgpRoutePropagation` (`bool`): Optional. A value indicating whether this route overrides overlapping BGP routes regardless of LPM.
  - `dnsServerIps` (`array`): Optional. The DNS servers to associate with the virtual network.
  - `enabled` (`bool`): Optional. Whether to create an associated virtual network. Defaults to 'true'.
  - `ipamPoolNumberOfIpAddresses` (`string`): Optional. Number of IP addresses to allocate from the pool. Only used when `addressPrefixes` is set to the resource ID of an IPAM pool.
  - `name` (`string`): Optional. The name of the virtual network to create.
    - Min length: 1
    - Max length: 64
  - `peerings` (`array`): Optional. Virtual Network Peering configurations.
    - `allowForwardedTraffic` (`bool`): Optional. Whether the forwarded traffic from the VMs in the local virtual network will be allowed/disallowed in remote virtual network. Default is true.
    - `allowGatewayTransit` (`bool`): Optional. If gateway links can be used in remote virtual networking to link to this virtual network. Default is false.
    - `allowVirtualNetworkAccess` (`bool`): Optional. Whether the VMs in the local virtual network space would be able to access the VMs in remote virtual network space. Default is true.
    - `doNotVerifyRemoteGateways` (`bool`): Optional. Do not verify the provisioning state of the remote gateway. Default is true.
    - `name` (`string`): Optional. The Name of VNET Peering resource. If not provided, default value will be peer-localVnetName-remoteVnetName.
    - `remotePeeringAllowForwardedTraffic` (`bool`): Optional. Whether the forwarded traffic from the VMs in the local virtual network will be allowed/disallowed in remote virtual network. Default is true.
    - `remotePeeringAllowGatewayTransit` (`bool`): Optional. If gateway links can be used in remote virtual networking to link to this virtual network. Default is false.
    - `remotePeeringAllowVirtualNetworkAccess` (`bool`): Optional. Whether the VMs in the local virtual network space would be able to access the VMs in remote virtual network space. Default is true.
    - `remotePeeringDoNotVerifyRemoteGateways` (`bool`): Optional. Do not verify the provisioning state of the remote gateway. Default is true.
    - `remotePeeringEnabled` (`bool`): Optional. Deploy the outbound and the inbound peering.
    - `remotePeeringName` (`string`): Optional. The name of the VNET Peering resource in the remove Virtual Network. If not provided, default value will be peer-remoteVnetName-localVnetName.
    - `remotePeeringUseRemoteGateways` (`bool`): Optional. If remote gateways can be used on this virtual network. If the flag is set to true, and allowGatewayTransit on remote peering is also true, virtual network will use gateways of remote virtual network for transit. Only one peering can have this flag set to true. This flag cannot be set if virtual network already has a gateway. Default is false.
    - `useRemoteGateways` (`bool`): Optional. If remote gateways can be used on this virtual network. If the flag is set to true, and allowGatewayTransit on remote peering is also true, virtual network will use gateways of remote virtual network for transit. Only one peering can have this flag set to true. This flag cannot be set if virtual network already has a gateway. Default is false.
  - `subnets` (`array`): Optional. The subnet type.
    - `addressPrefix` (`string`): Conditional. The address prefix for the subnet. Required if `addressPrefixes` is empty.
    - `addressPrefixes` (`array`): Conditional. List of address prefixes for the subnet. Required if `addressPrefix` is empty.
    - `delegation` (`string`): Optional. The delegation to enable on the subnet.
    - `ipamPoolPrefixAllocations` (`array`): Conditional. The address space for the subnet, allocated from an IPAM pool. Required when `addressPrefix` and `addressPrefixes` are empty and the Virtual Network address space is configured to use an IPAM pool.
      - `numberOfIpAddresses` (`string`), required: Required. Number of IP addresses to allocate from the pool.
      - `pool` (`object`), required: Required. The IPAM pool to allocate the subnet address space from.
        - `id` (`string`), required: Required. The resource ID of the IPAM pool.
    - `name` (`string`), required: Required. The Name of the subnet resource.
    - `networkSecurityGroupResourceId` (`string`): Optional. The resource ID of the network security group to assign to the subnet.
    - `privateEndpointNetworkPolicies` (`string`): Optional. enable or disable apply network policies on private endpoint in the subnet.
      - Allowed values: `Disabled`, `Enabled`, `NetworkSecurityGroupEnabled`, `RouteTableEnabled`
    - `privateLinkServiceNetworkPolicies` (`string`): Optional. enable or disable apply network policies on private link service in the subnet.
      - Allowed values: `Disabled`, `Enabled`
    - `routes` (`array`): Optional. An array of custom routes.
      - `name` (`string`), required: Required. Name of the route table route.
      - `properties` (`object`), required: Required. Properties of the route table route.
        - `addressPrefix` (`string`): Optional. The destination CIDR to which the route applies.
        - `hasBgpOverride` (`bool`): Optional. A value indicating whether this route overrides overlapping BGP routes regardless of LPM.
        - `nextHopIpAddress` (`string`): Optional. The IP address packets should be forwarded to. Next hop values are only allowed in routes where the next hop type is VirtualAppliance.
        - `nextHopType` (`string`), required: Required. The type of Azure hop the packet should be sent to.
          - Allowed values: `Internet`, `None`, `VirtualAppliance`, `VirtualNetworkGateway`, `VnetLocal`
    - `routeTableResourceId` (`string`): Optional. The resource ID of the route table to assign to the subnet.
    - `securityRules` (`array`): Optional. The security group rules to apply to the subnet.
      - `name` (`string`), required: Required. The name of the security rule.
      - `properties` (`object`), required: Required. The properties of the security rule.
        - `access` (`string`), required: Required. Whether network traffic is allowed or denied.
          - Allowed values: `Allow`, `Deny`
        - `description` (`string`): Optional. The description of the security rule.
        - `destinationAddressPrefix` (`string`): Optional. The destination address prefix. CIDR or destination IP range. Asterisk "*" can also be used to match all source IPs. Default tags such as "VirtualNetwork", "AzureLoadBalancer" and "Internet" can also be used.
        - `destinationAddressPrefixes` (`array`): Optional. The destination address prefixes. CIDR or destination IP ranges.
        - `destinationApplicationSecurityGroupResourceIds` (`array`): Optional. The resource IDs of the application security groups specified as destination.
        - `destinationPortRange` (`string`): Optional. The destination port or range. Integer or range between 0 and 65535. Asterisk "*" can also be used to match all ports.
        - `destinationPortRanges` (`array`): Optional. The destination port ranges.
        - `direction` (`string`), required: Required. The direction of the rule. The direction specifies if rule will be evaluated on incoming or outgoing traffic.
          - Allowed values: `Inbound`, `Outbound`
        - `priority` (`int`), required: Required. Required. The priority of the rule. The value can be between 100 and 4096. The priority number must be unique for each rule in the collection. The lower the priority number, the higher the priority of the rule.
          - Min value: 100
          - Max value: 4096
        - `protocol` (`string`), required: Required. Network protocol this rule applies to.
          - Allowed values: `*`, `Ah`, `Esp`, `Icmp`, `Tcp`, `Udp`
        - `sourceAddressPrefix` (`string`): Optional. The CIDR or source IP range. Asterisk "*" can also be used to match all source IPs. Default tags such as "VirtualNetwork", "AzureLoadBalancer" and "Internet" can also be used. If this is an ingress rule, specifies where network traffic originates from.
        - `sourceAddressPrefixes` (`array`): Optional. The CIDR or source IP ranges.
        - `sourceApplicationSecurityGroupResourceIds` (`array`): Optional. The resource IDs of the application security groups specified as source.
        - `sourcePortRange` (`string`): Optional. The source port or range. Integer or range between 0 and 65535. Asterisk "*" can also be used to match all ports.
        - `sourcePortRanges` (`array`): Optional. The source port ranges.
    - `serviceEndpointPolicies` (`array`): Optional. An array of service endpoint policies.
      - `>Any_other_property<` (`any`)
    - `serviceEndpoints` (`array`): Optional. The service endpoints to enable on the subnet.

## Outputs

| Name | Type | Description |
| :-- | :-- | :-- |
| `networkSecurityGroup` | `array` | An array of Network Security Groups. |
| `routeTable` | `array` | An array of Route Tables. |
| `subnetNames` | `array` | The names of the deployed subnets. |
| `virtualNetworkId` | `string` | The Virtual Network Resource Id. |
| `virtualNetworkName` | `string` | The Virtual Network Name. |

## Cross-referenced Modules

| Symbolic Name | Path | Description |
| :-- | :-- | :-- |
| `networkSecurityGroup` | `br/public:avm/res/network/network-security-group:0.5.4` | This module deploys a Network Security Group (NSG). |
| `routeTable` | `br/public:avm/res/network/route-table:0.5.0` | This module deploys a User Defined Route Table (UDR). |
| `virtualNetwork` | `br/public:avm/res/network/virtual-network:0.10.2` | This module deploys a Virtual Network (vNet). |
