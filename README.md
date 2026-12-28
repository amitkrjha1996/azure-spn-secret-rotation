# Azure SPN Secret Rotation

A PowerShell 7 project for service principal credential inventory, expiry reporting, and safe rotation workflows. The starter release runs in MOCK mode without an Azure subscription or credentials.

![CI](https://github.com/amitkrjha1996/azure-spn-secret-rotation/actions/workflows/ci.yml/badge.svg)

## Features
- Synthetic SPN inventory and expiry reporting.
- Configurable 180-day and 365-day example policies.
- CSV reports and redacted JSONL audit events.
- Pester tests and GitHub Actions CI.
- Read-only Microsoft Graph credential metadata adapter.
- Azure Key Vault secret-version storage adapter accepting SecureString.
- Mock rotation lifecycle covering replacement, storage, validation, overlap, approval, and rollback.
- Mock email and Microsoft Teams Adaptive Card previews with a delivery-status record.
- Live expiry notifications from Microsoft Graph to email and/or Teams, gated by manual workflow confirmation and a protected GitHub Environment.
- Mock mode remains the default; live notifications are a separate notification-only entry point.

## Architecture

See the [architecture diagram and component boundaries](docs/architecture.md) for the mock lifecycle, read-only Microsoft Graph inventory, Key Vault storage primitive, notification path, and CI tests.

## Quick start
Requires PowerShell 7.4+.

    pwsh -NoProfile -File ./scripts/Invoke-SpnRotation.ps1 -Mode Mock -OutputPath ./out

Run tests with Pester:

    Install-Module Pester -MinimumVersion 5.0 -Scope CurrentUser -Force
    Invoke-Pester ./tests -Output Detailed

## Run the lifecycle simulator

    Import-Module ./modules/MockRotationLifecycle.psm1
    $start = [datetimeoffset]::UtcNow
    $state = New-MockRotationState -OldCredentialId 'sample-old-key' -OverlapHours 24
    Invoke-MockRotationLifecycle -State $state -NowUtc $start
    Invoke-MockRotationLifecycle -State $state -NowUtc $start.AddHours(24)
    Invoke-MockRotationLifecycle -State $state -NowUtc $start.AddHours(25) -ApproveRetirement

This simulator uses synthetic identifiers only. It does not create Azure credentials or call Graph/Key Vault. Failure switches can simulate storage or validation failures; the old credential remains active in both cases.

## Preview email and Teams notifications

The mock entry point generates three local files in `./out`:

- `notification-email-preview.txt`: readable email subject/body preview.
- `teams-card-preview.json`: Microsoft Teams Adaptive Card payload preview.
- `notification-delivery.json`: explicitly records `preview_only_not_sent` for both channels.

Run the normal mock command to generate them alongside the expiry report. These are previews only. No email, Teams message, webhook, or external request is sent, and no recipient or webhook URL is needed.

## Live notifications

Live notification setup, required Microsoft Graph permissions, Teams Workflows configuration, GitHub Environment secrets, and approval steps are documented in [docs/live-notifications.md](docs/live-notifications.md). The live workflow reads tenant application credential metadata and sends expiry summaries only. It does not rotate or delete credentials. Do not enable the live workflow until the `notifications-live` environment has required reviewers and all secrets are configured.

## Safety model
A future live rotation adapter must create a replacement, store it securely, validate it by acquiring a token, allow an approved overlap period, and only then retire the old credential. Failed validation must preserve the previous credential. Cleanup must never be inferred from age alone.

The current entry point is mock-only. Azure adapters are separate, limited building blocks: Graph inventory is read-only, and Key Vault storage requires a caller-supplied SecureString and PowerShell confirmation. No end-to-end live rotation or credential deletion is implemented.

## Structure
- scripts: mock-only entry point
- modules: mock lifecycle, live notification, Azure Graph, and Key Vault adapters
- config: safe sample policy
- tests: Pester coverage
- docs: architecture, setup, security, and Azure integration

## CI verification

The [latest verified PowerShell CI run](https://github.com/amitkrjha1996/azure-spn-secret-rotation/actions/runs/52256543769) completed successfully after the architecture documentation update. The workflow runs the Pester test suite. This validates the repository's automated tests, not a live Azure credential rotation.

## Roadmap
- [x] Mock inventory and expiry reporting
- [x] Configurable policy examples
- [x] Pester tests and CI
- [x] Read-only Microsoft Graph inventory adapter
- [x] SecureString-based Key Vault storage primitive
- [x] Mock replacement, validation, overlap, approval, and rollback lifecycle
- [ ] Token-validation and end-to-end non-production rotation
- [x] Mock email and Teams notification previews
- [x] Configurable live email and Teams expiry notifications with explicit confirmation and protected-environment gate
- [ ] Non-production integration tests

Read docs/security.md and docs/azure-integration.md before considering live integration. Never publish tenant IDs, application IDs from an employer, credentials, Key Vault names, exports, or internal scripts. This project is not affiliated with Microsoft.
