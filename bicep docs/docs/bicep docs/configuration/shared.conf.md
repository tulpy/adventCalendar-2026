# configuration

## Navigation

- [Resource Types](#resource-types)
- [Parameters](#parameters)
- [Exported Variables](#exported-variables)
- [Outputs](#outputs)

## Resource Types

_No resources are declared in this module._

## Parameters

_No parameters are declared in this module._

## Exported Variables

| Name | Type | Description |
| :-- | :-- | :-- |
| `commonResourceGroupNames` | `array` |  |
| `customNames` | `object` |  |
| `delimiter` | `object` |  |
| `locPrefixes` | `object` |  |
| `resPrefixes` | `object` |  |
| `sharedNSGrulesInbound` | `array` |  |
| `sharedNSGrulesOutbound` | `array` |  |
| `sharedRoutes` | `array` |  |

### `commonResourceGroupNames`

- Allowed values: `alertsRG`, `ascExportRG`, `networkWatcherRG`

- Min length: 3

- Max length: 3

### `customNames`

- Properties:
  - `actionGroup` (`string`), required
    - Allowed values: ``
  - `actionGroupShort` (`string`), required
    - Allowed values: ``
  - `networkRg` (`string`), required
    - Allowed values: ``
  - `virtualNetwork` (`string`), required
    - Allowed values: ``

### `delimiter`

- Properties:
  - `dash` (`string`), required
    - Allowed values: `-`
  - `none` (`string`), required
    - Allowed values: ``

### `locPrefixes`

- Properties:
  - `australiacentral` (`string`), required
    - Allowed values: `auc`
  - `australiacentral2` (`string`), required
    - Allowed values: `auc2`
  - `australiaeast` (`string`), required
    - Allowed values: `syd`
  - `australiasoutheast` (`string`), required
    - Allowed values: `ause`
  - `brazilsouth` (`string`), required
    - Allowed values: `brs`
  - `brazilsoutheast` (`string`), required
    - Allowed values: `brse`
  - `canadacentral` (`string`), required
    - Allowed values: `canc`
  - `canadaeast` (`string`), required
    - Allowed values: `cane`
  - `centralindia` (`string`), required
    - Allowed values: `cin`
  - `centralus` (`string`), required
    - Allowed values: `cus`
  - `centraluseuap` (`string`), required
    - Allowed values: `cuseuap`
  - `eastasia` (`string`), required
    - Allowed values: `ea`
  - `eastus` (`string`), required
    - Allowed values: `eus`
  - `eastus2` (`string`), required
    - Allowed values: `eus2`
  - `eastus2euap` (`string`), required
    - Allowed values: `eus2euap`
  - `francecentral` (`string`), required
    - Allowed values: `frc`
  - `francesouth` (`string`), required
    - Allowed values: `frs`
  - `germanynorth` (`string`), required
    - Allowed values: `gern`
  - `germanywestcentral` (`string`), required
    - Allowed values: `gerwc`
  - `japaneast` (`string`), required
    - Allowed values: `jae`
  - `japanwest` (`string`), required
    - Allowed values: `jaw`
  - `jioindiacentral` (`string`), required
    - Allowed values: `jioinc`
  - `jioindiawest` (`string`), required
    - Allowed values: `jioinw`
  - `koreacentral` (`string`), required
    - Allowed values: `koc`
  - `koreasouth` (`string`), required
    - Allowed values: `kors`
  - `northcentralus` (`string`), required
    - Allowed values: `ncus`
  - `northeurope` (`string`), required
    - Allowed values: `neu`
  - `norwayeast` (`string`), required
    - Allowed values: `nore`
  - `norwaywest` (`string`), required
    - Allowed values: `norw`
  - `southafricanorth` (`string`), required
    - Allowed values: `san`
  - `southafricawest` (`string`), required
    - Allowed values: `saw`
  - `southcentralus` (`string`), required
    - Allowed values: `scus`
  - `southeastasia` (`string`), required
    - Allowed values: `sea`
  - `southindia` (`string`), required
    - Allowed values: `sin`
  - `swedencentral` (`string`), required
    - Allowed values: `swc`
  - `switzerlandnorth` (`string`), required
    - Allowed values: `swn`
  - `switzerlandwest` (`string`), required
    - Allowed values: `sww`
  - `uaecentral` (`string`), required
    - Allowed values: `uaec`
  - `uaenorth` (`string`), required
    - Allowed values: `uaen`
  - `uksouth` (`string`), required
    - Allowed values: `uks`
  - `ukwest` (`string`), required
    - Allowed values: `ukw`
  - `westcentralus` (`string`), required
    - Allowed values: `wcus`
  - `westeurope` (`string`), required
    - Allowed values: `weu`
  - `westindia` (`string`), required
    - Allowed values: `win`
  - `westus` (`string`), required
    - Allowed values: `wus`
  - `westus2` (`string`), required
    - Allowed values: `wus2`
  - `westus3` (`string`), required
    - Allowed values: `wus3`

### `resPrefixes`

- Properties:
  - `apiManagement` (`string`), required
    - Allowed values: `apim`
  - `appInsights` (`string`), required
    - Allowed values: `aai`
  - `appServiceEnvironment` (`string`), required
    - Allowed values: `ase`
  - `appServicePlan` (`string`), required
    - Allowed values: `asp`
  - `containerRegistry` (`string`), required
    - Allowed values: `acr`
  - `keyVault` (`string`), required
    - Allowed values: `akv`
  - `logAnalyticsWorkspace` (`string`), required
    - Allowed values: `law`
  - `networkSecurityGroup` (`string`), required
    - Allowed values: `nsg`
  - `resourceGroup` (`string`), required
    - Allowed values: `arg`
  - `routeTable` (`string`), required
    - Allowed values: `udr`
  - `serviceBus` (`string`), required
    - Allowed values: `sb`
  - `storage` (`string`), required
    - Allowed values: `sta`
  - `userAssignedIdentity` (`string`), required
    - Allowed values: `uai`
  - `virtualNetwork` (`string`), required
    - Allowed values: `vnt`

### `sharedNSGrulesInbound`

- Min length: 2

- Max length: 2

### `sharedNSGrulesOutbound`

- Min length: 5

- Max length: 5

### `sharedRoutes`

- Min length: 1

- Max length: 1

- Properties:
  - `name` (`string`), required
    - Allowed values: `FROM-subnet-TO-default-0.0.0.0-0`
  - `properties` (`object`), required
    - `addressPrefix` (`string`), required
      - Allowed values: `0.0.0.0/0`
    - `nextHopIpAddress` (`string`), required
      - Allowed values: `10.1.1.1`
    - `nextHopType` (`string`), required
      - Allowed values: `VirtualAppliance`

## Outputs

_No outputs are declared in this module._
