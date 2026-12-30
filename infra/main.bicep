// App 3 "kuma" - Managed VM (Linux) tier: Ubuntu 24.04 B1s VM running Uptime Kuma + Caddy (HTTPS)
// in Docker, with Azure Monitor Agent -> Log Analytics, daily Azure Backup, alerts, and an
// external Application Insights availability test that watches the watcher.
targetScope = 'resourceGroup'

param code string
param app string = 'kuma'

@allowed([
  'prod'
])
param env string = 'prod'

param location string = resourceGroup().location

@description('SSH public key (required by Azure for Linux VMs even though SSH stays closed).')
param sshPublicKey string

@description('DNS label -> <label>.<region>.cloudapp.azure.com (must be unique in the region).')
param dnsLabel string

@description('GitHub "vm-ops" identity: Virtual Machine Contributor on this VM only (Run Command, restart).')
param vmOpsPrincipalId string

param alertEmail string

param enableBackup bool = true
param enableAvailabilityTest bool = true
param budgetAmount int = 20

var base = 'cust-${code}-${app}-${env}'
var fqdn = '${dnsLabel}.${location}.cloudapp.azure.com'
var tags = {
  customer: code
  app: app
  env: env
  tier: 'managed-vm-linux'
  managedBy: 'bicep'
  repo: 'cust-${code}-${app}'
}

var cloudInit = replace(replace(loadTextContent('cloud-init.yaml'), '__FQDN__', fqdn), '__ACME_EMAIL__', alertEmail)

module mon 'br/kit:monitoring:v0.1.0' = {
  name: 'monitoring'
  params: {
    name: base
    location: location
    dailyQuotaGb: 1
    tags: tags
  }
}

module vm 'br/kit:vm-linux:v0.3.0' = {
  name: 'vm'
  params: {
    name: base
    location: location
    vmSize: 'Standard_B2ats_v2'
    osDiskName: 'vmcusthw26kumaprod-osdisk-20261230-091853' // restored from backup 30 Dec 2026
    sshPublicKey: sshPublicKey
    dnsLabel: dnsLabel
    customDataBase64: base64(cloudInit)
    publicPorts: [
      80
      443
    ]
    sshSourceCidr: ''
    patchMode: 'AutomaticByPlatform'
    workspaceId: mon.outputs.workspaceId
    tags: tags
  }
}

resource vmRes 'Microsoft.Compute/virtualMachines@2024-07-01' existing = {
  name: 'vm-${base}'
}

// vm-ops identity: Virtual Machine Contributor on THIS VM only.
resource vmOpsRole 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(vmRes.id, vmOpsPrincipalId, '9980e02c-c2be-4d73-94e8-173b1dc7cf3c')
  scope: vmRes
  dependsOn: [
    vm
  ]
  properties: {
    principalId: vmOpsPrincipalId
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '9980e02c-c2be-4d73-94e8-173b1dc7cf3c')
    principalType: 'ServicePrincipal'
  }
}

module backup 'br/kit:vm-backup:v0.1.0' = if (enableBackup) {
  name: 'backup'
  params: {
    name: base
    location: location
    vmName: vm.outputs.vmName
    softDeleteState: 'Disabled'
    tags: tags
  }
}

module ag 'br/kit:action-group:v0.1.0' = {
  name: 'action-group'
  params: {
    name: base
    shortName: 'kuma-${code}'
    emails: [
      alertEmail
    ]
    tags: tags
  }
}

module cpuAlert 'br/kit:metric-alert:v0.1.0' = {
  name: 'alert-cpu'
  params: {
    name: 'alert-cpu-${base}'
    targetResourceId: vm.outputs.vmId
    metricNamespace: 'Microsoft.Compute/virtualMachines'
    metricName: 'Percentage CPU'
    operator: 'GreaterThan'
    threshold: 90
    aggregation: 'Average'
    windowSize: 'PT15M'
    severity: 2
    actionGroupId: ag.outputs.id
    tags: tags
  }
}

module availAlert 'br/kit:metric-alert:v0.1.0' = {
  name: 'alert-vm-availability'
  params: {
    name: 'alert-vm-availability-${base}'
    targetResourceId: vm.outputs.vmId
    metricNamespace: 'Microsoft.Compute/virtualMachines'
    metricName: 'VmAvailabilityMetric'
    operator: 'LessThan'
    threshold: 1
    aggregation: 'Average'
    windowSize: 'PT5M'
    evaluationFrequency: 'PT1M'
    severity: 1
    actionGroupId: ag.outputs.id
    tags: tags
  }
}

module webtest 'br/kit:availability-test:v0.1.0' = if (enableAvailabilityTest) {
  name: 'availability-test'
  params: {
    name: base
    location: location
    appInsightsId: mon.outputs.appInsightsId
    url: 'https://${fqdn}/'
    frequency: 900
    actionGroupId: ag.outputs.id
    tags: tags
  }
}

module budget 'br/kit:rg-budget:v0.1.0' = {
  name: 'budget'
  params: {
    name: base
    amount: budgetAmount
    startDate: '2026-12-01'
    emails: [
      alertEmail
    ]
  }
}

output vmName string = vm.outputs.vmName
output url string = 'https://${fqdn}'
output publicIp string = vm.outputs.publicIp
