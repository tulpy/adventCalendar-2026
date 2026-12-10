targetScope = 'subscription'

metadata name = 'ALZ Bicep - Read Existing Subscription Tags'
metadata description = 'Reads the tags currently applied to a Subscription so they can be merged with new tags.'

resource existingTags 'Microsoft.Resources/tags@2025-04-01' existing = {
  name: 'default'
}

@description('The tags currently applied to the subscription.')
output existingTags object = existingTags.properties.?tags ?? {}
