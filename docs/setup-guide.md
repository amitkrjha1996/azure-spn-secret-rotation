# Setup guide

## Prerequisites
- PowerShell 7.4+
- Git
- Pester 5 for tests

No Azure subscription or credentials are needed for mock mode.

## Run locally
From the repository root:

    pwsh -NoProfile -File ./scripts/Invoke-SpnRotation.ps1 -Mode Mock -OutputPath ./out
    Import-Csv ./out/expiry-report.csv
    Get-Content ./out/audit.jsonl
    Get-Content ./out/notification-email-preview.txt
    Get-Content ./out/teams-card-preview.json
    Get-Content ./out/notification-delivery.json

## Run tests

    Install-Module Pester -MinimumVersion 5.0 -Scope CurrentUser -Force
    Invoke-Pester ./tests -Output Detailed

## Troubleshooting
- If Pester is missing, install it for the current user in PowerShell 7.
- If the output directory is missing, the script creates it automatically.
- Live notification delivery is a separate manually triggered workflow. Follow [live-notifications.md](live-notifications.md) and configure the protected `notifications-live` environment before enabling it.
- Email and Teams outputs from mock mode are local previews only. Live delivery uses the separate `Send-SpnLiveNotifications.ps1` entry point and reads actual application credential metadata from Microsoft Graph.
- Follow your organization's endpoint policy for script execution; do not weaken system-wide policy.