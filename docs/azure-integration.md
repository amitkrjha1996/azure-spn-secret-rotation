# Azure adapter integration

This release adds deliberately limited Azure adapter building blocks. The main script remains MOCK-only. No workflow or script in this repository performs live credential rotation.

## Components

- modules/AzureGraphAdapter.psm1: read-only inventory of password-credential metadata for explicitly supplied application IDs. It never returns credential values.
- modules/AzureKeyVaultAdapter.psm1: stores a caller-supplied SecureString as a new Key Vault secret version. It returns metadata only and uses PowerShell ShouldProcess confirmation.
- modules/MockRotationLifecycle.psm1: deterministic, Azure-free simulation of replacement creation, storage, validation, overlap, approval, and rollback.

## Prerequisites

Use a dedicated non-production Entra tenant, test applications, and a dedicated test vault. Install the modules on an administrator-controlled workstation:

    Install-Module Microsoft.Graph.Authentication -Scope CurrentUser
    Install-Module Microsoft.Graph.Applications -Scope CurrentUser
    Install-Module Az.Accounts -Scope CurrentUser
    Install-Module Az.KeyVault -Scope CurrentUser

Authenticate outside this project using your organization's approved method. For Graph inventory, use the least-privileged read permission approved by your tenant administrator, commonly Application.Read.All. For Key Vault, grant only the required secret-write permission on the test vault. Prefer managed identity or workload identity federation where supported. Do not place tokens, client secrets, certificates, or vault credentials in this repository or workflow variables.

## Read-only Graph inventory

After establishing an approved Graph session:

    Import-Module ./modules/AzureGraphAdapter.psm1
    $inventory = Get-SpnGraphInventory -ApplicationIds @('00000000-0000-0000-0000-000000000000')
    $inventory | Select-Object ApplicationName, ApplicationId, CredentialKeyId, EndDateTimeUtc

Use only application IDs belonging to a test tenant. The adapter outputs metadata, not secret values.

## Key Vault storage primitive

After authenticating to the dedicated test vault:

    Import-Module ./modules/AzureKeyVaultAdapter.psm1
    $secureValue = Read-Host 'Synthetic test value' -AsSecureString
    Save-SpnSecretToKeyVault -VaultName 'your-test-vault' -SecretName 'sample-app-next' -SecretValue $secureValue -WhatIf
    # Review the target, then rerun without -WhatIf to create a new secret version.

Never type a production credential into an interactive demo or CI run. The sample command uses a synthetic value only.

## Run the mock rotation lifecycle

    Import-Module ./modules/MockRotationLifecycle.psm1
    $start = [datetimeoffset]::UtcNow
    $state = New-MockRotationState -OldCredentialId 'sample-old-key' -OverlapHours 24
    Invoke-MockRotationLifecycle -State $state -NowUtc $start
    Invoke-MockRotationLifecycle -State $state -NowUtc $start.AddHours(24)
    Invoke-MockRotationLifecycle -State $state -NowUtc $start.AddHours(25) -ApproveRetirement

Use -FailStorage or -FailValidation to test failure handling. Both failure paths leave the old credential active. This is a synthetic state-machine demonstration only, not an Azure rotation.

## Why full rotation is not enabled yet

A safe end-to-end rotation requires a tested identity and permission model, creation of a replacement credential, immediate secure storage, actual token-acquisition validation against the target application, an enforced overlap period, and explicit approval before retiring the old credential. A failed step must leave the old credential untouched. Those destructive and tenant-specific steps are intentionally not implemented or run by this starter project.

The adapter functions and simulator are not a production-ready rotation service. Validate permissions, logging, throttling, rollback, and operational approvals in a dedicated non-production tenant before extending them.
