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
- Mock mode remains the only mode exposed by the main script.

## Quick start
Requires PowerShell 7.4+.

    pwsh -NoProfile -File ./scripts/Invoke-SpnRotation.ps1 -Mode Mock -OutputPath ./out

Run tests with Pester 5:

    Install-Module Pester -MinimumVersion 5.0 -Scope CurrentUser -Force
    Invoke-Pester ./tests -Output Detailed

## Safety model
A future live rotation adapter must create a replacement, store it securely, validate it by acquiring a token, allow an approved overlap period, and only then retire the old credential. Failed validation must preserve the previous credential. Cleanup must never be inferred from age alone.

The current entry point is mock-only. Azure adapters are separate, limited building blocks: Graph inventory is read-only, and Key Vault storage requires a caller-supplied SecureString and PowerShell confirmation. No end-to-end live rotation or credential deletion is implemented.

## Structure
- scripts: mock-only entry point
- modules: isolated Azure Graph and Key Vault adapters
- config: safe sample policy
- tests: Pester coverage
- docs: architecture, setup, security, and Azure integration

## Roadmap
- [x] Mock inventory and expiry reporting
- [x] Configurable policy examples
- [x] Pester tests and CI
- [x] Read-only Microsoft Graph inventory adapter
- [x] SecureString-based Key Vault storage primitive
- [ ] Token-validation and end-to-end non-production rotation
- [ ] Email and Teams notifications
- [ ] Non-production integration tests

Read docs/security.md and docs/azure-integration.md before considering live integration. Never publish tenant IDs, application IDs from an employer, credentials, Key Vault names, exports, or internal scripts. This project is not affiliated with Microsoft.
