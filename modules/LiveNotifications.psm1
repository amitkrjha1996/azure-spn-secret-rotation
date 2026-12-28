Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-RequiredEnvironmentValue {
    param([Parameter(Mandatory)][string]$Name)
    $value = [Environment]::GetEnvironmentVariable($Name)
    if ([string]::IsNullOrWhiteSpace($value)) { throw "Required environment setting '$Name' is missing." }
    return $value
}

function Get-SpnGraphAccessToken {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$TenantId,[Parameter(Mandatory)][string]$ClientId,[Parameter(Mandatory)][string]$ClientSecret)
    $uri = "https://login.microsoftonline.com/$TenantId/oauth2/v2.0/token"
    $body = @{ client_id=$ClientId; client_secret=$ClientSecret; scope='https://graph.microsoft.com/.default'; grant_type='client_credentials' }
    try {
        $response = Invoke-RestMethod -Method Post -Uri $uri -ContentType 'application/x-www-form-urlencoded' -Body $body
        if ([string]::IsNullOrWhiteSpace([string]$response.access_token)) { throw 'Missing access token.' }
        return [string]$response.access_token
    } catch { throw 'Microsoft Entra authentication failed. Check tenant/app settings and Graph admin consent. Response details were suppressed to protect credentials.' }
}

function Get-SpnCredentialExpiryReport {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$AccessToken,[ValidateRange(1,365)][int]$WarningDays=30,[datetimeoffset]$NowUtc=[DateTimeOffset]::UtcNow)
    $headers = @{ Authorization="Bearer $AccessToken"; Accept='application/json' }
    $uri = 'https://graph.microsoft.com/v1.0/applications?$select=id,appId,displayName,passwordCredentials&$top=100'
    $rows = [System.Collections.Generic.List[object]]::new()
    try {
        while (-not [string]::IsNullOrWhiteSpace($uri)) {
            $page = Invoke-RestMethod -Method Get -Uri $uri -Headers $headers
            foreach ($app in @($page.value)) {
                foreach ($credential in @($app.passwordCredentials)) {
                    if ($null -eq $credential.endDateTime) { continue }
                    $expiry = [DateTimeOffset]::Parse([string]$credential.endDateTime).ToUniversalTime()
                    $days = [math]::Floor(($expiry - $NowUtc).TotalDays)
                    $status = if ($days -lt 0) { 'Expired' } elseif ($days -le $WarningDays) { 'ExpiringSoon' } else { 'Healthy' }
                    $rows.Add([pscustomobject]@{ ApplicationName=[string]$app.displayName; ApplicationId=[string]$app.appId; CredentialId=[string]$credential.keyId; CredentialName=[string]$credential.displayName; ExpiresAtUtc=$expiry.ToString('o'); DaysRemaining=$days; Status=$status })
                }
            }
            $nextLink = $null
            if ($page -is [System.Collections.IDictionary]) {
                $nextLink = $page['@odata.nextLink']
            } elseif ($null -ne $page.PSObject.Properties['@odata.nextLink']) {
                $nextLink = $page.'@odata.nextLink'
            }
            $uri = [string]$nextLink
        }
    } catch { throw 'Microsoft Graph inventory retrieval failed. Check Application.Read.All consent and tenant access. Response details were suppressed.' }
    return @($rows)
}

function New-SpnNotificationSummary {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object[]]$Report,[ValidateRange(1,365)][int]$WarningDays=30,[datetimeoffset]$GeneratedAtUtc=[DateTimeOffset]::UtcNow)
    $alerts = @($Report | Where-Object { $_.Status -in @('Expired','ExpiringSoon') } | Sort-Object DaysRemaining,ApplicationName)
    [pscustomobject]@{
        GeneratedAtUtc=$GeneratedAtUtc.ToString('o')
        TotalCredentials=@($Report).Count
        Expired=@($Report | Where-Object Status -eq 'Expired').Count
        ExpiringSoon=@($Report | Where-Object Status -eq 'ExpiringSoon').Count
        Healthy=@($Report | Where-Object Status -eq 'Healthy').Count
        WarningDays=$WarningDays
        Alerts=$alerts
    }
}

function Send-SpnGraphEmailNotification {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$AccessToken,[Parameter(Mandatory)][string]$Sender,[Parameter(Mandatory)][string]$Recipient,[Parameter(Mandatory)][psobject]$Summary)
    if (@($Summary.Alerts).Count -eq 0) { $alertLines='No credentials are expired or within the warning window.' }
    else {
        $alertLines = (@($Summary.Alerts | Select-Object -First 40 | ForEach-Object { "- $($_.ApplicationName) | $($_.CredentialName) | $($_.Status) | $($_.DaysRemaining) day(s) | expires $($_.ExpiresAtUtc)" }) -join [Environment]::NewLine)
    }
    $bodyText = @"
Azure service principal credential expiry summary

Generated (UTC): $($Summary.GeneratedAtUtc)
Credentials checked: $($Summary.TotalCredentials)
Expired: $($Summary.Expired)
Expiring soon: $($Summary.ExpiringSoon)
Healthy: $($Summary.Healthy)
Warning window: $($Summary.WarningDays) days

$alertLines

This is an expiry report only. No credentials were created, changed, or deleted.
"@
    $payload = @{ message=@{ subject="[SPN Monitor] $($Summary.Expired) expired, $($Summary.ExpiringSoon) expiring soon"; body=@{contentType='Text';content=$bodyText}; toRecipients=@(@{emailAddress=@{address=$Recipient}}) }; saveToSentItems=$false }
    $headers = @{ Authorization="Bearer $AccessToken"; 'Content-Type'='application/json' }
    $uri = "https://graph.microsoft.com/v1.0/users/$([uri]::EscapeDataString($Sender))/sendMail"
    try { Invoke-RestMethod -Method Post -Uri $uri -Headers $headers -Body ($payload | ConvertTo-Json -Depth 10) | Out-Null }
    catch { throw 'Microsoft Graph email delivery failed. Verify Mail.Send consent, sender mailbox access, and recipient address. Response details were suppressed.' }
}

function Send-SpnTeamsNotification {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$WebhookUrl,[Parameter(Mandatory)][psobject]$Summary)
    $facts = @(
        @{title='Credentials checked';value=[string]$Summary.TotalCredentials},
        @{title='Expired';value=[string]$Summary.Expired},
        @{title='Expiring soon';value=[string]$Summary.ExpiringSoon},
        @{title='Healthy';value=[string]$Summary.Healthy}
    )
    $alertBlocks = @($Summary.Alerts | Select-Object -First 20 | ForEach-Object { @{type='TextBlock';text="$($_.ApplicationName) | $($_.CredentialName) | $($_.Status) | $($_.DaysRemaining) day(s)";wrap=$true} })
    if ($alertBlocks.Count -eq 0) { $alertBlocks=@(@{type='TextBlock';text='No credentials are expired or within the warning window.';wrap=$true}) }
    $body = @(
        @{type='TextBlock';text='Service principal credential expiry';size='Large';weight='Bolder'},
        @{type='FactSet';facts=$facts},
        @{type='TextBlock';text="Generated UTC: $($Summary.GeneratedAtUtc)";isSubtle=$true;wrap=$true}
    ) + $alertBlocks + @(@{type='TextBlock';text='Expiry monitoring only. No credentials were created, changed, or deleted.';isSubtle=$true;wrap=$true})
    $payload = @{type='message';attachments=@(@{contentType='application/vnd.microsoft.card.adaptive';content=@{'$schema'='https://adaptivecards.io/schemas/adaptive-card.json';type='AdaptiveCard';version='1.4';body=$body}})}
    try { Invoke-RestMethod -Method Post -Uri $WebhookUrl -ContentType 'application/json' -Body ($payload | ConvertTo-Json -Depth 15) | Out-Null }
    catch { throw 'Teams notification delivery failed. Verify the Teams Workflows webhook URL and workflow status. Response details were suppressed.' }
}

function Invoke-SpnLiveNotifications {
    [CmdletBinding()]
    param([ValidateRange(1,365)][int]$WarningDays=30,[datetimeoffset]$NowUtc=[DateTimeOffset]::UtcNow)
    $tenant=Get-RequiredEnvironmentValue -Name 'SPN_GRAPH_TENANT_ID'
    $client=Get-RequiredEnvironmentValue -Name 'SPN_GRAPH_CLIENT_ID'
    $secret=Get-RequiredEnvironmentValue -Name 'SPN_GRAPH_CLIENT_SECRET'
    $teamsUrl=[Environment]::GetEnvironmentVariable('SPN_TEAMS_WEBHOOK_URL')
    $sender=[Environment]::GetEnvironmentVariable('SPN_NOTIFICATION_FROM')
    $recipient=[Environment]::GetEnvironmentVariable('SPN_NOTIFICATION_TO')
    $sendEmail=(-not [string]::IsNullOrWhiteSpace($sender)) -and (-not [string]::IsNullOrWhiteSpace($recipient))
    $sendTeams=-not [string]::IsNullOrWhiteSpace($teamsUrl)
    if (-not $sendEmail -and -not $sendTeams) { throw 'Configure either SPN_TEAMS_WEBHOOK_URL or both SPN_NOTIFICATION_FROM and SPN_NOTIFICATION_TO.' }
    if ((-not [string]::IsNullOrWhiteSpace($sender)) -xor (-not [string]::IsNullOrWhiteSpace($recipient))) { throw 'Configure both SPN_NOTIFICATION_FROM and SPN_NOTIFICATION_TO for email delivery.' }
    $token=Get-SpnGraphAccessToken -TenantId $tenant -ClientId $client -ClientSecret $secret
    $report=@(Get-SpnCredentialExpiryReport -AccessToken $token -WarningDays $WarningDays -NowUtc $NowUtc)
    $summary=New-SpnNotificationSummary -Report $report -WarningDays $WarningDays -GeneratedAtUtc $NowUtc
    $channels=[System.Collections.Generic.List[string]]::new()
    if ($sendEmail) { Send-SpnGraphEmailNotification -AccessToken $token -Sender $sender -Recipient $recipient -Summary $summary; $channels.Add('email') }
    if ($sendTeams) { Send-SpnTeamsNotification -WebhookUrl $teamsUrl -Summary $summary; $channels.Add('teams') }
    [pscustomobject]@{Mode='LiveNotifications';CredentialsChecked=$summary.TotalCredentials;Expired=$summary.Expired;ExpiringSoon=$summary.ExpiringSoon;Healthy=$summary.Healthy;Alerts=@($summary.Alerts).Count;ChannelsSent=@($channels)}
}

Export-ModuleMember -Function Get-SpnGraphAccessToken,Get-SpnCredentialExpiryReport,New-SpnNotificationSummary,Send-SpnGraphEmailNotification,Send-SpnTeamsNotification,Invoke-SpnLiveNotifications
