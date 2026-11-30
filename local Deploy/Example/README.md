---
title: Basic Catalog
description: Configure a catalog, security groups, access packages, and assignment policies.
---

Deploy a catalog, configurable security groups, access packages, and assignment policies.
Bicep local deployment is experimental and is enabled in [bicepconfig.json](../bicepconfig.json).

## What This Deploys

- One catalog to contain access packages and group resources
- One security group and catalog resource entry per `securityGroups` item
- One access package and assignment policy per `accessPackages` item (packages have no resource roles in this example)

Registering a group in the catalog does not add it to an access package.
The template does not create access package assignments.

## Files in This Example

| File | Purpose |
| --- | --- |
| [main.bicep](./main.bicep) | Defines the local deployment parameters, creates the catalog, security groups, catalog resource entries, access packages, and assignment policies, and returns their IDs. |
| [main.bicepparam](./main.bicepparam) | Provides sample catalog, security-group, and access-package values. It reads the two access tokens from environment variables. |
| [shared.type.bicep](./shared.type.bicep) | Defines the shared, sealed input types for catalogs, access packages, security groups, approval settings, reviews, and approver/reviewer subjects. |
| [get_access_token.py](./get_access_token.py) | Acquires Microsoft Graph tokens interactively with MSAL and prints PowerShell commands for setting them. Its group token also requests PIM permissions. |
| [set-tokens.ps1](./set-tokens.ps1) | Runs the Python token helper and sets the resulting tokens in the current PowerShell session. |
| [README.md](./README.md) | Documents the example's prerequisites, inputs, deployment steps, and validation. |

## Configure the Catalog and Access Packages

Edit `catalog` and `accessPackages` in [main.bicepparam](./main.bicepparam).
The catalog requires `displayName`, `description`, `isExternallyVisible`, `catalogType`, and `state`.
Each access package requires `displayName` and `description`, with optional assignment policy, approval, and review settings.
Catalog `description`, `catalogType`, and `state`, and package `description` may be `null`, but the fields must still be included.
The permitted fields and their types are defined in [shared.type.bicep](./shared.type.bicep).
Unrecognised fields are rejected during validation.
For optional Boolean and integer approval or review settings, omit unused properties instead of setting them to `null`.

The default policy allows member users to request access, accepts requests, grants assignments for 365 days, and permits extensions.
Approval and access reviews are disabled by default.
Replace the sample approver and reviewer group IDs with IDs from the target tenant before deploying.

## Configure Security Groups

Edit `securityGroups` in [main.bicepparam](./main.bicepparam).
Each item requires `uniqueName`, `displayName`, and `description`.
Keep `uniqueName` stable and distinct for each group across deployments.
The sample includes three groups.

The template creates groups and registers them in the catalog using serial loops.
Each catalog entry references the matching group's ID.
Set `securityGroups` to `[]` to skip creating and registering groups; this does not delete existing groups.

## Configure Approvals

Set `requestApprovalSettings.isApprovalRequired` or `isApprovalRequiredForExtension` to `true` to require approval.
Provide at least one approval stage with a primary approver.
The approval mode defaults to `SingleStage` when approval is required.
When both approval flags are `false`, the template uses `NoApproval` and sends no stages.

The bundled extension schema omits fallback and escalation approvers supported by the current handler.
Rebuild and publish the local extension after changing its source.

## Configure Access Reviews

Set `reviewSettings` on an access package to enable periodic assignment reviews.
For `reviewerType: 'Reviewers'`, provide at least one reviewer with a valid user or group ID in the target tenant.
Enabled reviews require an explicit UTC `startDateTime`; the template passes this value through unchanged, so redeployments do not move the review schedule.
Omit `reviewSettings` or set `isEnabled` to `false` to disable reviews.

## Prerequisites

- Bicep CLI with local deployment support
- Git LFS installed to download the published extension
- Microsoft Graph API token with `EntitlementManagement.ReadWrite.All` permission
- Microsoft Graph API token with `Group.ReadWrite.All` and `User.Read.All` permissions for group operations
- Published extension in `../entitlementmgmt-ext`

If the extension was not downloaded during checkout, run `git lfs pull` after installing Git LFS.

## Set Access Tokens

Obtain Microsoft Graph access tokens for the target tenant using your organisation's approved process.
Set `ENTITLEMENT_TOKEN` and `GROUP_USER_TOKEN` in the shell that runs Bicep.
The parameter file reads these variables; keep the tokens out of source control.

The optional [set-tokens.ps1](./set-tokens.ps1) helper uses Python 3, the `msal` package, and interactive browser sign-in.
It also requests `PrivilegedEligibilitySchedule.ReadWrite.AzureADGroup` and `RoleManagementPolicy.ReadWrite.AzureADGroup` for PIM scenarios, although this example does not deploy PIM resources.
Use separately acquired tokens if those additional permissions are not needed.
To use the helper, run it from this directory in the same PowerShell session as the deployment:

```powershell
./set-tokens.ps1
```

## Deploy

```bash
# From this directory
bicep local-deploy main.bicepparam
```

The deployment returns `catalogId`, `accessPackageIds`, and `policyIds`.

## Validate

From this directory, build and lint the example without saving compiled parameters containing tokens:

```bash
bicep build main.bicep --stdout > /dev/null
bicep build-params main.bicepparam --stdout > /dev/null
bicep lint main.bicep
```

Run the local extension regression tests with the .NET 9 SDK:

```bash
dotnet run --project ../tests/ReviewSettings/ReviewSettings.csproj
```

These tests use mocked Graph responses and do not deploy resources.

## Clean Up

Remove the example access packages and catalog in the Microsoft Entra admin center when they are no longer needed.
Remove the security groups separately if they are no longer required.
