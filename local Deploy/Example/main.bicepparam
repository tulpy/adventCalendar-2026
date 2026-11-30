using './main.bicep'

param catalog = {
  displayName: 'Platform Landing Zone Catalog'
  description: 'A catalog for Platform Landing Zone Access Packages'
  isExternallyVisible: false
  catalogType: 'userManaged'
  state: 'published'
}

param securityGroups = [
  {
    uniqueName: 'NetOps-Security-Group'
    displayName: 'NetOps Security Group'
    description: 'Security group for the NetOps persona'
  }
  {
    uniqueName: 'SecOps-Security-Group'
    displayName: 'SecOps Security Group'
    description: 'Security group for the SecOps persona'
  }
  {
    uniqueName: 'Platform-Security-Group'
    displayName: 'Platform Security Group'
    description: 'Security group for the Platform persona'
  }
]

param accessPackages = [
  {
    displayName: 'Network Operations Access Package'
    description: 'Access package for the Network Operations persona'
    isHidden: false
  }
  {
    displayName: 'Security Operations Access Package'
    description: 'Access package for the Security Operations persona'
    isHidden: false
    requestApprovalSettings: {
      isApprovalRequired: true
      isApprovalRequiredForExtension: false
      isRequestorJustificationRequired: true
      approvalMode: 'SingleStage'
      approvalStages: [
        {
          approvalStageTimeOutInDays: 14
          isApproverJustificationRequired: true
          isEscalationEnabled: false
          primaryApprovers: [
            {
              oDataType: '#microsoft.graph.groupMembers'
              groupId: 'a73366e3-ded1-4ff2-91d5-50161e08f6ef'
              description: 'Group members as approvers'
            }
          ]
        }
      ]
    }
    reviewSettings: {
      isEnabled: true
      recurrenceType: 'quarterly'
      reviewerType: 'Reviewers'
      startDateTime: '2027-01-15T00:00:00Z'
      durationInDays: 14
      reviewers: [
        {
          oDataType: '#microsoft.graph.groupMembers'
          groupId: '1c83163c-a879-4f1a-9e20-c3b3c46adccd'
          description: 'Group members as reviewers'
        }
      ]
    }
  }
]

// Get token: python3 Scripts/get_access_token.py
param entitlementToken = readEnvironmentVariable('ENTITLEMENT_TOKEN', '')
param groupUserToken = readEnvironmentVariable('GROUP_USER_TOKEN', '')
