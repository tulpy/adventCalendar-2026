targetScope = 'local'

import {
  accessPackageCatalogType
  accessPackageType
  securityGroupType
} from './shared.type.bicep'

// Set Authnetication for the entire module to use the entitlement management API with the provided token
extension entitlementmgmt with {
  entitlementToken: entitlementToken
  groupUserToken: groupUserToken
}

@description('Catalog properties for organising access packages. This catalog is not externally visible and is user-managed.')
param catalog accessPackageCatalogType

@description('Array of access packages to create within the catalog. Each access package can optionally include properties for its assignment policy.')
param accessPackages accessPackageType[]

@description('Security groups to create and add to the catalog. Use an empty array to skip group creation.')
param securityGroups securityGroupType[]

@secure()
@description('Entitlement Management API token (Graph API token with EntitlementManagement.ReadWrite.All permission)')
param entitlementToken string

@secure()
@description('Microsoft Graph API Bearer Token for Group and User operations (requires Group.ReadWrite.All and User.Read.All)')
param groupUserToken string

@batchSize(1)
@description('Security groups to create within the catalog.')
resource securityGroup 'securityGroup' = [
  for group in securityGroups: {
    uniqueName: group.uniqueName
    displayName: group.displayName
    description: group.description
  }
]

@description('Catalog for organizing access packages.')
resource accessPackageCatalog 'accessPackageCatalog' = {
  displayName: catalog.displayName
  // Keep direct access so an omitted property does not silently become null.
  #disable-next-line use-safe-access
  description: catalog.description
  isExternallyVisible: catalog.isExternallyVisible
  #disable-next-line use-safe-access
  catalogType: catalog.catalogType
  #disable-next-line use-safe-access
  state: catalog.state
}

@batchSize(1)
@description('Resources representing security groups within the catalog.')
resource catalogResourceSecurityGroup 'accessPackageCatalogResource' = [
  for (group, i) in securityGroups: {
    catalogId: accessPackageCatalog.id
    originId: securityGroup[i].id
    originSystem: 'AadGroup'
    displayName: securityGroup[i].displayName
    description: 'Security group "${group.displayName}" added to catalog "${catalog.displayName}"'
  }
]

@batchSize(1)
@description('Access packages to create within the catalog. Each access package can optionally include properties for its assignment policy.')
resource accessPackage 'accessPackage' = [
  for pkg in accessPackages: {
    displayName: pkg.displayName
    // Keep direct access so an omitted description does not silently become null.
    #disable-next-line use-safe-access
    description: pkg.description
    catalogId: accessPackageCatalog.id
    isHidden: pkg.?isHidden ?? false
  }
]

@batchSize(1)
@description('Assignment policies for each access package. Each policy is generated based on the corresponding access package and can be customized with optional properties in the input array.')
resource assignmentPolicy 'accessPackageAssignmentPolicy' = [
  for (pkg, i) in accessPackages: {
    displayName: 'Policy: ${pkg.displayName}'
    description: pkg.?policyDescription ?? 'Policy for ${pkg.displayName}'
    accessPackageId: accessPackage[i].id
    allowedTargetScope: pkg.?allowedTargetScope ?? 'AllMemberUsers'
    requestorSettings: {
      scopeType: pkg.?requestorScopeType ?? 'AllExistingDirectoryMemberUsers'
      acceptRequests: pkg.?acceptRequests ?? true
    }
    requestApprovalSettings: {
      isApprovalRequired: pkg.?requestApprovalSettings.?isApprovalRequired ?? false
      isApprovalRequiredForExtension: pkg.?requestApprovalSettings.?isApprovalRequiredForExtension ?? false
      isRequestorJustificationRequired: pkg.?requestApprovalSettings.?isRequestorJustificationRequired ?? false
      approvalMode: pkg.?requestApprovalSettings.?isApprovalRequired == true || pkg.?requestApprovalSettings.?isApprovalRequiredForExtension == true
        ? pkg.?requestApprovalSettings.?approvalMode ?? 'SingleStage'
        : 'NoApproval'
      // The bundled extension schema omits fallback and escalation approvers supported by the handler.
      approvalStages: (pkg.?requestApprovalSettings.?isApprovalRequired == true || pkg.?requestApprovalSettings.?isApprovalRequiredForExtension == true) && pkg.?requestApprovalSettings.?approvalMode != 'NoApproval'
        ? any(pkg.?requestApprovalSettings.?approvalStages ?? [])
        : []
    }
    durationInDays: pkg.?durationInDays ?? 365
    canExtend: pkg.?canExtend ?? true
    reviewSettings: pkg.?reviewSettings.?isEnabled == true ? pkg.?reviewSettings : null
  }
]

@description('Output the created catalog ID.')
output catalogId string = accessPackageCatalog.id

@description('Output array of created access package IDs for reference.')
output accessPackageIds array = [for (pkg, i) in accessPackages: accessPackage[i].id]

@description('Output array of created assignment policy IDs for reference.')
output policyIds array = [for (pkg, i) in accessPackages: assignmentPolicy[i].id]
