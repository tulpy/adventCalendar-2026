@export()
@sealed()
@description('Catalog properties for organising access packages.')
type accessPackageCatalogType = {
  @description('Display name of the catalog.')
  displayName: string

  @description('Description of the catalog. May be null.')
  description: string?

  @description('Whether the catalog is visible to external users.')
  isExternallyVisible: bool

  @description('Type of the catalog, such as userManaged. May be null.')
  catalogType: string?

  @description('State of the catalog, such as published. May be null.')
  state: string?
}

@export()
@sealed()
@description('Access package properties and optional assignment policy settings.')
type accessPackageType = {
  @description('Display name of the access package.')
  displayName: string

  @description('Description of the access package. May be null.')
  description: string?

  @description('Whether the access package is hidden from requestors. Defaults to false.')
  isHidden: bool?

  @description('Description of the assignment policy.')
  policyDescription: string?

  @description('Who is allowed to request the access package. Defaults to AllMemberUsers.')
  allowedTargetScope: accessPackageAllowedTargetScopeType?

  @description('Scope of requestors allowed by the policy. Defaults to AllExistingDirectoryMemberUsers.')
  requestorScopeType: string?

  @description('Whether the policy accepts requests. Defaults to true.')
  acceptRequests: bool?

  @description('Approval settings for assignment and extension requests.')
  requestApprovalSettings: accessPackageApprovalSettingsType?

  @description('Number of days assignments remain active. Defaults to 365.')
  durationInDays: int?

  @description('Whether assignees can request an extension. Defaults to true.')
  canExtend: bool?

  @description('Periodic access review settings for the assignment policy.')
  reviewSettings: accessPackageReviewSettingsType?
}

type accessPackageAllowedTargetScopeType = 'NotSpecified' | 'AllMemberUsers' | 'AllDirectoryUsers' | 'AllConfiguredConnectedOrganizationUsers' | 'AllExistingConnectedOrganizationUsers' | 'AllExternalUsers' | 'SpecificDirectoryUsers' | 'SpecificConnectedOrganizationUsers' | 'NoSubjects'

@sealed()
@description('Approval settings for an access package assignment policy.')
type accessPackageApprovalSettingsType = {
  @description('Whether initial assignment requests require approval.')
  isApprovalRequired: bool?

  @description('Whether extension requests require approval.')
  isApprovalRequiredForExtension: bool?

  @description('Whether requestors must provide a justification.')
  isRequestorJustificationRequired: bool?

  @description('Approval routing mode, such as SingleStage, Serial, Parallel, or NoApproval.')
  approvalMode: string?

  @description('Approval stages and their approvers.')
  approvalStages: accessPackageApprovalStageType[]?
}

@sealed()
@description('An approval stage and its approver settings.')
type accessPackageApprovalStageType = {
  @description('Number of days before a pending request is automatically denied.')
  approvalStageTimeOutInDays: int?

  @description('Whether approvers must provide a justification.')
  isApproverJustificationRequired: bool?

  @description('Whether approval requests escalate when primary approvers do not respond.')
  isEscalationEnabled: bool?

  @description('Number of minutes to wait before escalation.')
  escalationTimeInMinutes: int?

  @description('Primary approvers for the stage.')
  primaryApprovers: accessPackageSubjectType[]?

  @description('Fallback primary approvers for the stage.')
  fallbackPrimaryApprovers: accessPackageSubjectType[]?

  @description('Approvers used when escalation is enabled.')
  escalationApprovers: accessPackageSubjectType[]?

  @description('Fallback escalation approvers for the stage.')
  fallbackEscalationApprovers: accessPackageSubjectType[]?
}

@sealed()
@description('Periodic review settings for access package assignments.')
type accessPackageReviewSettingsType = {
  @description('Whether periodic reviews are enabled.')
  isEnabled: bool?

  @description('Interval for recurring reviews, such as monthly or quarterly.')
  recurrenceType: string?

  @description('Who reviews assignments: Self, Reviewers, or Manager.')
  reviewerType: string?

  @description('UTC start date and time for enabled reviews.')
  startDateTime: string?

  @description('Number of days reviewers have to respond.')
  durationInDays: int?

  @description('Reviewers used when reviewerType is Reviewers.')
  reviewers: accessPackageSubjectType[]?

  @description('Whether to show access recommendations to reviewers.')
  isAccessRecommendationEnabled: bool?

  @description('Whether reviewers must provide a justification.')
  isApprovalJustificationRequired: bool?

  @description('Action to take when reviewers do not respond.')
  accessReviewTimeoutBehavior: string?
}

@sealed()
@description('A user, group, manager, or connected organization used as an approver or reviewer.')
type accessPackageSubjectType = {
  @description('Microsoft Graph user-set type, such as #microsoft.graph.singleUser.')
  oDataType: string?

  @description('Object ID of the referenced subject.')
  id: string?

  @description('Description of the subject.')
  description: string?

  @description('Whether the subject is a backup.')
  isBackup: bool?

  @description('Manager depth for a requestorManager subject.')
  managerLevel: int?

  @description('User object ID, mapped to id by the extension.')
  userId: string?

  @description('Group object ID, mapped to id by the extension.')
  groupId: string?

  @description('Connected organization ID.')
  connectedOrganizationId: string?
}

@export()
@sealed()
@description('Security group properties for creating a group and adding it to the catalog.')
type securityGroupType = {
  @minLength(1)
  @description('Stable unique name used to identify the security group across deployments.')
  uniqueName: string

  @minLength(1)
  @description('Display name of the security group.')
  displayName: string

  @description('Description of the security group.')
  description: string
}