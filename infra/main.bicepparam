using 'main.bicep'

param code = readEnvironmentVariable('CODE', 'tst')
param sshPublicKey = readEnvironmentVariable('SSH_PUBLIC_KEY', 'ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPlaceholderPlaceholderPlaceholderPlace placeholder')
param dnsLabel = readEnvironmentVariable('DNS_LABEL', 'kuma-tst-000000')
param vmOpsPrincipalId = readEnvironmentVariable('VMOPS_PRINCIPAL_ID', '00000000-0000-0000-0000-000000000000')
param alertEmail = readEnvironmentVariable('ALERT_EMAIL', 'nobody@example.com')
