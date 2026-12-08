require 'open3'
require 'yaml'

root = File.expand_path('../..', __dir__)
workflow_dir = File.join(root, '.github', 'workflows')
release = YAML.safe_load(File.read(File.join(workflow_dir, 'release.yml')))
stack = YAML.safe_load(File.read(File.join(workflow_dir, 'release-stack.yml')))
reusable = YAML.safe_load(File.read(File.join(workflow_dir, 'deploy.yml')))

def check(label, condition)
  abort "FAIL: #{label}" unless condition

  puts "PASS: #{label}"
end

events = stack.fetch('on') { stack.fetch(true) }
check('stack release is manual-only', events.keys == ['workflow_dispatch'])

group = lambda do |workflow|
  workflow.fetch('concurrency').fetch('group')
    .gsub('${{ github.workflow }}', workflow.fetch('name'))
    .gsub('${{ github.ref }}', 'refs/heads/main')
end
check('stack and standard releases are serialized', group.call(stack) == group.call(release))

jobs = stack.fetch('jobs')
preview = jobs.fetch('what-if').fetch('with')
deploy = jobs.fetch('deploy').fetch('with')
shared_inputs = %w[
  artifactName configKey deploymentLevel deploymentStackName environmentName
  location subscriptionId type actionOnUnmanageResourceGroups
  actionOnUnmanageResources denySettingsMode denySettingsExcludedPrincipals description
]
check('preview and deploy target the same stack configuration',
      shared_inputs.all? { |input| preview.fetch(input) == deploy.fetch(input) })
check('release uses deployment stacks', preview.fetch('type') == 'deploymentStack')
check('stack name is stable', !preview.fetch('deploymentStackName').strip.empty? &&
      !preview.fetch('deploymentStackName').include?('${{'))
check('unmanaged resources and resource groups are detached',
      preview.fetch('actionOnUnmanageResources') == 'detach' &&
      preview.fetch('actionOnUnmanageResourceGroups') == 'detach')
check('stack deny mode is configurable and defaults to denyWriteAndDelete',
      preview.fetch('denySettingsMode') ==
        "${{ vars.DEPLOYMENT_STACK_DENY_SETTINGS_MODE || 'denyWriteAndDelete' }}")
check('principal exclusions are configured through a repository variable',
      preview.fetch('denySettingsExcludedPrincipals') ==
        '${{ vars.DEPLOYMENT_STACK_DENY_SETTINGS_EXCLUDED_PRINCIPALS }}')
check('preview precedes stack creation',
      preview.fetch('deploymentType') == 'whatIf' &&
      deploy.fetch('deploymentType') == 'create' &&
      jobs.fetch('deploy').fetch('needs') == ['what-if'])

steps = reusable.fetch('jobs').fetch('deploy').fetch('steps')
actions = steps.select { |step| step['uses'] == 'azure/bicep-deploy@v2' }
stack_inputs_forwarded = actions.all? do |action|
  inputs = action.fetch('with')
  inputs.fetch('name').include?('inputs.deploymentStackName') &&
    inputs.fetch('action-on-unmanage-resourcegroups').include?('inputs.actionOnUnmanageResourceGroups')
end
check('all scopes forward the stack name and resource-group lifecycle setting',
      actions.length == 3 && stack_inputs_forwarded)
principal_input = reusable.fetch('on') { reusable.fetch(true) }
  .fetch('workflow_call').fetch('inputs').fetch('denySettingsExcludedPrincipals')
check('principal exclusions are an optional reusable workflow input',
      principal_input.fetch('type') == 'string' && !principal_input.fetch('required'))
principal_inputs_forwarded = actions.all? do |action|
  action.fetch('with').fetch('deny-settings-excluded-principals').strip ==
    "${{ inputs.type == 'deploymentStack' && inputs.denySettingsExcludedPrincipals || '' }}"
end
check('all scopes forward principal exclusions only for stack operations',
      actions.length == 3 && principal_inputs_forwarded)
legacy_actions = actions.select do |action|
  %w[resourceGroup subscription].include?(action.fetch('with').fetch('scope'))
end
legacy_input_forwarded = legacy_actions.all? do |action|
  action.fetch('with').fetch('action-on-unmanage-resourcegroups').include?('inputs.actionOnUnmanageManagementgroup')
end
check('legacy resource-group lifecycle input remains supported',
      legacy_actions.length == 2 && legacy_input_forwarded)

validator = steps.find { |step| step['name'] == 'Validate Deployment Inputs' }.fetch('run')
cases = [
  ['ordinary deployment', 'deployment', 'create', '', true],
  ['ordinary preview', 'deployment', 'whatIf', '', true],
  ['named stack creation', 'deploymentStack', 'create', 'platform-identity', true],
  ['named stack preview', 'deploymentStack', 'whatIf', 'platform-identity', true],
  ['unnamed stack creation', 'deploymentStack', 'create', '', false],
  ['unnamed stack preview', 'deploymentStack', 'whatIf', '', false],
  ['whitespace-only stack name', 'deploymentStack', 'create', " \t ", false]
]

cases.each do |label, type, operation, stack_name, succeeds|
  env = {
    'DEPLOYMENT_LEVEL' => 'subscription',
    'DEPLOYMENT_OPERATION' => operation,
    'DEPLOYMENT_STACK_NAME' => stack_name,
    'DEPLOYMENT_TYPE' => type,
    'DENY_SETTINGS_MODE' => 'none',
    'DENY_SETTINGS_EXCLUDED_PRINCIPALS' => ''
  }
  output, status = Open3.capture2e(env, 'bash', '-eu', '-c', validator)
  valid = status.success? == succeeds
  valid &&= output.include?('deploymentStackName is required') unless succeeds
  abort "FAIL: #{label}: #{output.strip}" unless valid

  puts "PASS: #{label}"
end

principal = '00000000-0000-0000-0000-000000000001'
deny_cases = [
  ['preview exclusions with denyDelete', 'deploymentStack', 'whatIf', 'denyDelete', principal, true],
  ['creation with multiple exclusions', 'deploymentStack', 'create', 'denyWriteAndDelete',
   "#{principal}, 00000000-0000-0000-0000-000000000002", true],
  ['exclusions with deny mode disabled', 'deploymentStack', 'whatIf', 'none', principal, false],
  ['exclusions with deny mode missing', 'deploymentStack', 'create', '', principal, false],
  ['comma-only exclusions', 'deploymentStack', 'create', 'denyWriteAndDelete', ' , , ', false,
   'denySettingsExcludedPrincipals must include'],
  ['active deny mode without exclusions', 'deploymentStack', 'create', 'denyWriteAndDelete', '', true],
  ['disabled deny mode without exclusions', 'deploymentStack', 'create', 'none', '', true],
  ['disabled deny mode with whitespace exclusions', 'deploymentStack', 'create', 'none', " \t ", true],
  ['ordinary deployment ignores exclusions', 'deployment', 'create', 'none', principal, true]
]

deny_cases.each do |label, type, operation, mode, principals, succeeds, error|
  env = {
    'DEPLOYMENT_LEVEL' => 'subscription',
    'DEPLOYMENT_OPERATION' => operation,
    'DEPLOYMENT_STACK_NAME' => 'platform-identity',
    'DEPLOYMENT_TYPE' => type,
    'DENY_SETTINGS_MODE' => mode,
    'DENY_SETTINGS_EXCLUDED_PRINCIPALS' => principals
  }
  output, status = Open3.capture2e(env, 'bash', '-eu', '-c', validator)
  valid = status.success? == succeeds
  unless succeeds
    valid &&= output.include?(error || 'denySettingsExcludedPrincipals requires denySettingsMode')
  end
  abort "FAIL: #{label}: #{output.strip}" unless valid

  puts "PASS: #{label}"
end
