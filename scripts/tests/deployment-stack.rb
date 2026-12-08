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
  actionOnUnmanageResources denySettingsMode description
]
check('preview and deploy target the same stack configuration',
      shared_inputs.all? { |input| preview.fetch(input) == deploy.fetch(input) })
check('release uses deployment stacks', preview.fetch('type') == 'deploymentStack')
check('stack name is stable', !preview.fetch('deploymentStackName').strip.empty? &&
      !preview.fetch('deploymentStackName').include?('${{'))
check('unmanaged resources and resource groups are detached',
      preview.fetch('actionOnUnmanageResources') == 'detach' &&
      preview.fetch('actionOnUnmanageResourceGroups') == 'detach')
check('stack does not add deny restrictions', preview.fetch('denySettingsMode') == 'none')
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
    'DEPLOYMENT_TYPE' => type
  }
  output, status = Open3.capture2e(env, 'bash', '-eu', '-c', validator)
  valid = status.success? == succeeds
  valid &&= output.include?('deploymentStackName is required') unless succeeds
  abort "FAIL: #{label}: #{output.strip}" unless valid

  puts "PASS: #{label}"
end
