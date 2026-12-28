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
- Live mode is intentionally rejected in this starter release.
- Email and Teams outputs are local previews only. The delivery status must say `preview_only_not_sent`; no message is transmitted.
- Follow your organization's endpoint policy for script execution; do not weaken system-wide policy.