Set-StrictMode -Version Latest

function Get-SpnGraphInventory {
    [CmdletBinding()]
    param([Parameter(Mandatory)][ValidatePattern('^[0-9a-fA-F]{8}-([0-9a-fA-F]{4}-){3}[0-9a-fA-F]{12}

    if (-not (Get-Command Get-MgApplication -ErrorAction SilentlyContinue)) {
        throw "Microsoft.Graph.Applications is required. Install it with: Install-Module Microsoft.Graph.Applications -Scope CurrentUser"
    }
    if (-not (Get-Command Get-MgContext -ErrorAction SilentlyContinue)) {
        throw "Microsoft.Graph.Authentication is required."
    }
    $context = Get-MgContext
    if (-not $context -or -not $context.TenantId) {
        throw "No Microsoft Graph session found. Authenticate separately using an approved identity."
    }

    foreach ($applicationId in $ApplicationIds) {
        $app = Get-MgApplication -Filter "appId eq '$applicationId'" -Property Id,AppId,DisplayName,PasswordCredentials -ErrorAction Stop
        foreach ($item in $app) {
            foreach ($credential in $item.PasswordCredentials) {
                [pscustomobject]@{
                    ApplicationName = $item.DisplayName
                    ApplicationId = $item.AppId
                    ApplicationObjectId = $item.Id
                    CredentialKeyId = $credential.KeyId
                    CredentialDisplayName = $credential.DisplayName
                    StartDateTimeUtc = if ($credential.StartDateTime) { $credential.StartDateTime.ToUniversalTime().ToString('o') } else { $null }
                    EndDateTimeUtc = if ($credential.EndDateTime) { $credential.EndDateTime.ToUniversalTime().ToString('o') } else { $null }
                    CredentialValue = $null
                }
            }
        }
    }
}
Export-ModuleMember -Function Get-SpnGraphInventory
)][string[]]$ApplicationIds)

    if (-not (Get-Command Get-MgApplication -ErrorAction SilentlyContinue)) {
        throw "Microsoft.Graph.Applications is required. Install it with: Install-Module Microsoft.Graph.Applications -Scope CurrentUser"
    }
    if (-not (Get-Command Get-MgContext -ErrorAction SilentlyContinue)) {
        throw "Microsoft.Graph.Authentication is required."
    }
    $context = Get-MgContext
    if (-not $context -or -not $context.Account) {
        throw "No Microsoft Graph session found. Authenticate separately using an approved identity."
    }

    foreach ($applicationId in $ApplicationIds) {
        $app = Get-MgApplication -Filter "appId eq '$applicationId'" -Property Id,AppId,DisplayName,PasswordCredentials -ErrorAction Stop
        foreach ($item in $app) {
            foreach ($credential in $item.PasswordCredentials) {
                [pscustomobject]@{
                    ApplicationName = $item.DisplayName
                    ApplicationId = $item.AppId
                    ApplicationObjectId = $item.Id
                    CredentialKeyId = $credential.KeyId
                    CredentialDisplayName = $credential.DisplayName
                    StartDateTimeUtc = if ($credential.StartDateTime) { $credential.StartDateTime.ToUniversalTime().ToString('o') } else { $null }
                    EndDateTimeUtc = if ($credential.EndDateTime) { $credential.EndDateTime.ToUniversalTime().ToString('o') } else { $null }
                    CredentialValue = $null
                }
            }
        }
    }
}
Export-ModuleMember -Function Get-SpnGraphInventory
