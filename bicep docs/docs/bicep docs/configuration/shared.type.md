# configuration

## Navigation

- [Resource Types](#resource-types)
- [Parameters](#parameters)
- [Exported Types](#exported-types)
- [Outputs](#outputs)

## Resource Types

_No resources are declared in this module._

## Parameters

_No parameters are declared in this module._

## Exported Types

| Name | Type | Description |
| :-- | :-- | :-- |
| `actionGroupType` | `object` | The type for Azure Action Group configuration. |
| `budgetType` | `object` | The type for Azure Budget configuration. |
| `peeringType` | `object` | The type for virtual network peering configuration (Hub and Spoke). |
| `pimRoleAssignmentConfigurationType` | `array` | The type for Privileged Identity Management role assignment configuration. |
| `pimRoleAssignmentType` | `object` | The type for Privileged Identity Management role assignment. |
| `roleAssignmentConfigurationType` | `array` | The type for Role Assignment configuration. |
| `roleAssignmentType` | `object` | The type for Role Assignments. |
| `subnetType` | `array` | The type for subnets within a virtual network. |
| `tagsType` | `object` | The type for Azure Resource tags. |
| `virtualNetworkType` | `object` | The type for Azure Virtual Network configuration. |
| `vwanPeeringType` | `object` | The type for Azure Virtual WAN peering configuration (vWAN). |

### `actionGroupType`

- Properties:
  - `emailReceivers` (`array`): Optional. The list of email receivers that are part of this action group.
  - `groupShortName` (`string`): Optional. The shortname of the Action Group.
  - `name` (`string`): Optional. The name of the Action Group.
    - Min length: 1
    - Max length: 260

### `budgetType`

- Properties:
  - `budgets` (`array`): Optional. Budget  Type.
    - `amount` (`int`), required: Required. The total amount of cost or usage to track with the budget.
    - `category` (`string`): Optional. The category of the budget, whether the budget tracks cost or usage.
      - Allowed values: `Cost`, `Usage`
    - `contactEmails` (`array`): Conditional. The list of email addresses to send the budget notification to when the thresholds are exceeded. Required if neither `contactRoles` nor `actionGroups` was provided.
    - `name` (`string`), required: Required. The name of the budget.
      - Min length: 1
      - Max length: 63
    - `startDate` (`string`): Optional. The start date for the budget. Start date should be the first day of the month and cannot be in the past (except for the current month).
    - `thresholds` (`array`): Optional. Percent thresholds of budget for when to get a notification. Can be up to 5 thresholds, where each must be between 1 and 1000.
      - Max length: 5
    - `thresholdType` (`string`): Optional. The type of threshold to use for the budget. The threshold type can be either `Actual` or `Forecasted`.
      - Allowed values: `Actual`, `Forecasted`
  - `enabled` (`bool`): Optional. Deployment flag for Azure Budgets.

### `peeringType`

- Properties:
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

### `pimRoleAssignmentConfigurationType`

- Properties:
  - `deploymentSeedRandom` (`bool`): Optional. Random for the deployment name (true or false).
  - `duration` (`string`), required: The ISO 8601 time duration for eligibility.
  - `expirationType` (`string`): Defines how eligibility ends.
    - Allowed values: `AfterDateTime`, `AfterDuration`, `NoExpiration`
  - `justification` (`string`), required: Reason or note justifying the request.
  - `principalId` (`string`), required: Principal (user or service principal) object ID.
  - `requestType` (`string`), required: Type of eligibility request (e.g., AdminAssign, AdminExtend, etc.).
    - Allowed values: `AdminAssign`, `AdminExtend`, `AdminRemove`, `AdminRenew`, `AdminUpdate`, `SelfActivate`, `SelfDeactivate`, `SelfExtend`, `SelfRenew`
  - `roleDefinitionId` (`string`), required: ID of the role definition.

### `pimRoleAssignmentType`

- Properties:
  - `deploymentSeedRandom` (`bool`): Optional. Random for the deployment name (true or false).
  - `duration` (`string`), required: The ISO 8601 time duration for eligibility.
  - `expirationType` (`string`): Defines how eligibility ends.
    - Allowed values: `AfterDateTime`, `AfterDuration`, `NoExpiration`
  - `justification` (`string`), required: Reason or note justifying the request.
  - `principalId` (`string`), required: Principal (user or service principal) object ID.
  - `requestType` (`string`), required: Type of eligibility request (e.g., AdminAssign, AdminExtend, etc.).
    - Allowed values: `AdminAssign`, `AdminExtend`, `AdminRemove`, `AdminRenew`, `AdminUpdate`, `SelfActivate`, `SelfDeactivate`, `SelfExtend`, `SelfRenew`
  - `roleDefinitionId` (`string`), required: ID of the role definition.

### `roleAssignmentConfigurationType`

- Properties:
  - `condition` (`string`): Optional. The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container".
  - `conditionVersion` (`string`): Optional. Version of the condition.
    - Allowed values: `2.0`
  - `delegatedManagedIdentityResourceId` (`string`): Optional. The Resource Id of the delegated managed identity resource.
  - `description` (`string`): Optional. The description of the role assignment.
  - `name` (`string`): Optional. The name (as GUID) of the role assignment. If not provided, a GUID will be generated.
  - `principalId` (`string`), required: Required. The principal ID of the principal (user/group/identity) to assign the role to.
  - `principalType` (`string`): Optional. The principal type of the assigned principal ID.
    - Allowed values: `Device`, `ForeignGroup`, `Group`, `ServicePrincipal`, `User`
  - `resourceGroupName` (`string`): Name of the Resource Group to assign the RBAC role to. If Resource Group name is provided, and Subscription ID is provided, the module deploys at resource group level, therefore assigns the provided RBAC role to the resource group.
  - `roleDefinitionIdOrName` (`string`), required: Required. The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'.
  - `subscriptionId` (`string`): Subscription ID of the subscription to assign the RBAC role to. If no Resource Group name is provided, the module deploys at subscription level, therefore assigns the provided RBAC role to the subscription.
    - Max length: 36

### `roleAssignmentType`

- Properties:
  - `condition` (`string`): Optional. The conditions on the role assignment. This limits the resources it can be assigned to. e.g.: @Resource[Microsoft.Storage/storageAccounts/blobServices/containers:ContainerName] StringEqualsIgnoreCase "foo_storage_container".
  - `conditionVersion` (`string`): Optional. Version of the condition.
    - Allowed values: `2.0`
  - `delegatedManagedIdentityResourceId` (`string`): Optional. The Resource Id of the delegated managed identity resource.
  - `description` (`string`): Optional. The description of the role assignment.
  - `name` (`string`): Optional. The name (as GUID) of the role assignment. If not provided, a GUID will be generated.
  - `principalId` (`string`), required: Required. The principal ID of the principal (user/group/identity) to assign the role to.
  - `principalType` (`string`): Optional. The principal type of the assigned principal ID.
    - Allowed values: `Device`, `ForeignGroup`, `Group`, `ServicePrincipal`, `User`
  - `resourceGroupName` (`string`): Name of the Resource Group to assign the RBAC role to. If Resource Group name is provided, and Subscription ID is provided, the module deploys at resource group level, therefore assigns the provided RBAC role to the resource group.
  - `roleDefinitionIdOrName` (`string`), required: Required. The role to assign. You can provide either the display name of the role definition, the role definition GUID, or its fully qualified ID in the following format: '/providers/Microsoft.Authorization/roleDefinitions/c2f4ef07-c644-48eb-af81-4b1b4947fb11'.
  - `subscriptionId` (`string`): Subscription ID of the subscription to assign the RBAC role to. If no Resource Group name is provided, the module deploys at subscription level, therefore assigns the provided RBAC role to the subscription.
    - Max length: 36

### `subnetType`

- Properties:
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

### `tagsType`

- Properties:
  - `>Any_other_property<` (`string`)
  - `applicationName` (`string`), required
  - `contactEmail` (`string`), required
  - `costCenter` (`string`), required
  - `criticality` (`string`), required
    - Allowed values: `Tier0`, `Tier1`, `Tier2`, `Tier3`
  - `dataClassification` (`string`), required
    - Allowed values: `Confidential`, `Internal`, `Secret`, `Top Secret`
  - `environment` (`string`), required
    - Allowed values: `dev`, `prd`, `sbx`, `tst`
  - `iac` (`string`), required
    - Allowed values: `Bicep`
  - `owner` (`string`), required

### `virtualNetworkType`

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

### `vwanPeeringType`

- Properties:
  - `associatedRouteTableResourceId` (`string`): Optional. The resource ID of the virtual hub route table to associate to the virtual hub connection (this virtual network). If left blank/empty default route table will be associated.
  - `enabled` (`bool`): Optional. Whether to create virtual hub connection.
  - `enableInternetSecurity` (`bool`): Optional. Enable internet security.
  - `propagatedLabels` (`array`), required: Optional. An array of virtual hub route table labels to propagate routes to. If left blank/empty default label will be propagated to only.
  - `propagatedRouteTablesResourceIds` (`array`), required: Optional. An array of virtual hub route table resource IDs to propagate routes to. If left blank/empty default route table will be propagated to only.
  - `routingIntentEnabled` (`bool`): Optional. Indicates whether routing intent is enabled on the Virtual HUB within the virtual WAN.

## Outputs

_No outputs are declared in this module._
