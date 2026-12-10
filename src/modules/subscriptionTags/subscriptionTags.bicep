targetScope = 'subscription'

metadata name = 'ALZ Bicep - Subscription Tags module'
metadata description = 'This module applies a set of tags to an Azure Subscription.'
metadata version = '1.0.0'
metadata author = 'Insight APAC Platform Engineering'

@description('Optional. Tags to apply to the subscription. If not provided, existing tags are removed (unless onlyUpdate is set to true).')
param tags object = {}

@description('Optional. Instead of overwriting the existing tags, combine them with the new tags.')
param onlyUpdate bool = false

module readExistingTags 'readExistingTags.bicep' = if (onlyUpdate) {
  name: '${deployment().name}-ReadTags'
}

// readExistingTags is only deployed (and its output only accessed) when onlyUpdate is true, so the null branch is never evaluated.
#disable-next-line BCP318
var newTags = onlyUpdate ? union(readExistingTags.outputs.existingTags, tags) : tags

resource tag 'Microsoft.Resources/tags@2025-04-01' = {
  name: 'default'
  properties: {
    tags: newTags
  }
}

@description('The name of the tags resource.')
output name string = tag.name

@description('The applied tags.')
output tags object = newTags

@description('The resource ID of the applied tags.')
output resourceId string = tag.id
