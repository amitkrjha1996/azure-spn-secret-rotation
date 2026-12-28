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

## Run tests

    Install-Module Pester -MinimumVersion 5.0 -Scope CurrentUser -Force
    Invoke-Pester ./tests -Output Detailed

## Troubleshooting
- If Pester is missing, install it for the current user in PowerShell 7.
- If the output directory is missing, the script creates it automatically.
- Live mode is intentionally rejected in this starter release.
- Follow your organization's endpoint policy for script execution; do not weaken system-wide policy.