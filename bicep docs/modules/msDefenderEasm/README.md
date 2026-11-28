# ALZ Bicep - MS Defender EASM Module

ALZ Bicep Module used to set up EASM

## Navigation

- [Resource Types](#resource-types)
- [Parameters](#parameters)
- [Outputs](#outputs)

## Resource Types

| Resource Type | Existing |
| :-- | :-- |
| `Microsoft.Easm/workspaces@2023-04-01-preview` | No |

## Parameters

| Name | Type | Required | Description |
| :-- | :-- | :-- | :-- |
| `instanceName` | `string` | Yes | The name of the Defender EASM instance |
| `location` | `string` | Yes | The location of the resource group |
| `tags` | `object` | No | The tags to apply to the Defender EASM instance |

### `tags`

- Default value: `{}`

- Properties:
  - `>Any_other_property<` (`any`)

## Outputs

| Name | Type | Description |
| :-- | :-- | :-- |
| `defenderEASMName` | `string` |  |
