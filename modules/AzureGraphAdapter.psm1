Set-StrictMode -Version Latest

function Get-SpnGraphInventory {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string[]]$ApplicationIds
    )

    foreach ($id in $ApplicationIds) {
        if ($id -notmatch '^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$') {
            throw 'Each ApplicationId must be a valid GUID.'
        }
    }
    if (-not (Get-Command Get-MgApplication -ErrorAction SilentlyContinue)) {
        throw 'Microsoft.Graph.Applications is required. Install-Module Microsoft.Graph.Applications -Scope CurrentUser'
    }
    if (-not (Get-Command Get-MgContext -ErrorAction SilentlyContinue)) {
        throw 'Microsoft.Graph.Authentication is required.'
    }
    $context = Get-MgContext
    if (-not $context -or -not $context.TenantId) {
        throw 'No Microsoft Graph session found. Authenticate separately using an approved identity.'
    }

    foreach ($applicationId in $ApplicationIds) {
        $filter = "appId eq '$applicationId'"
        $applications = Get-MgApplication -Filter $filter -Property @('Id','AppId','DisplayName','PasswordCredentials') -ErrorAction Stop
        foreach ($app in $applications) {
            foreach ($credential in $app.PasswordCredentials) {
                [pscustomobject]@{
                    ApplicationName = $app.DisplayName
                    ApplicationId = $app.AppId
                    ApplicationObjectId = $app.Id
                    CredentialKeyId = $credential.KeyId
                    CredentialDisplayName = $credential.DisplayName
                    StartDateTimeUtc = if ($credential.StartDateTime) { $credential.StartDateTime.ToUniversalTime().ToString('o') } else { $null }
                    EndDateTimeUtc = if ($credential.EndDateTime) { $credential.EndDateTime.ToUniversalTime().ToString('o') } else { $null }
                }
            }
        }
    }
}

Export-ModuleMember -Function Get-SpnGraphInventory
