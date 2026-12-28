BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    Import-Module (Join-Path $root 'modules/LiveNotifications.psm1') -Force
}
Describe 'Live notification module payload and inventory tests' {
    It 'maps Graph password credential metadata to expiry statuses' {
        Mock Invoke-RestMethod -ModuleName LiveNotifications {
            return @{
                value = @(
                    @{
                        displayName='sample-app'
                        appId='00000000-0000-0000-0000-000000000001'
                        passwordCredentials=@(
                            @{ endDateTime='2026-01-10T00:00:00Z'; keyId='sample-key'; displayName='automation' },
                            @{ endDateTime='2026-05-01T00:00:00Z'; keyId='healthy-key'; displayName='long-lived' }
                        )
                    }
                )
            }
        }
        $now=[datetimeoffset]'2026-01-01T00:00:00Z'
        $result=@(Get-SpnCredentialExpiryReport -AccessToken 'fake-token' -WarningDays 30 -NowUtc $now)
        $result.Count | Should -Be 2
        ($result | Where-Object CredentialId -eq 'sample-key').Status | Should -Be 'ExpiringSoon'
        ($result | Where-Object CredentialId -eq 'healthy-key').Status | Should -Be 'Healthy'
    }
    It 'creates a summary containing only metadata counts and alert rows' {
        $report=@(
            [pscustomobject]@{ApplicationName='demo';CredentialName='key';CredentialId='id-1';DaysRemaining=-1;Status='Expired'},
            [pscustomobject]@{ApplicationName='demo2';CredentialName='key2';CredentialId='id-2';DaysRemaining=90;Status='Healthy'}
        )
        $summary=New-SpnNotificationSummary -Report $report -GeneratedAtUtc ([datetimeoffset]'2026-01-01T00:00:00Z')
        $summary.TotalCredentials | Should -Be 2
        $summary.Expired | Should -Be 1
        $summary.Alerts.Count | Should -Be 1
    }
    It 'posts an email payload through Graph without logging the token' {
        $script:capturedEmailBody=$null
        Mock Invoke-RestMethod -ModuleName LiveNotifications {
            $script:capturedEmailBody=$Body
            return $null
        }
        $summary=[pscustomobject]@{
            GeneratedAtUtc='2026-01-01T00:00:00Z';TotalCredentials=1;Expired=1;ExpiringSoon=0;Healthy=0;WarningDays=30
            Alerts=@([pscustomobject]@{ApplicationName='demo';CredentialName='key';Status='Expired';DaysRemaining=-1;ExpiresAtUtc='2025-12-31T00:00:00Z'})
        }
        Send-SpnGraphEmailNotification -AccessToken 'never-log-this-token' -Sender 'sender@example.test' -Recipient 'recipient@example.test' -Summary $summary
        $payload=$script:capturedEmailBody | ConvertFrom-Json
        $payload.message.toRecipients[0].emailAddress.address | Should -Be 'recipient@example.test'
        $payload.message.body.content | Should -Match 'demo'
        $script:capturedEmailBody | Should -Not -Match 'never-log-this-token'
    }
    It 'posts a Teams Adaptive Card payload' {
        $script:capturedTeamsBody=$null
        Mock Invoke-RestMethod -ModuleName LiveNotifications {
            $script:capturedTeamsBody=$Body
            return $null
        }
        $summary=[pscustomobject]@{
            GeneratedAtUtc='2026-01-01T00:00:00Z';TotalCredentials=1;Expired=0;ExpiringSoon=1;Healthy=0;WarningDays=30
            Alerts=@([pscustomobject]@{ApplicationName='demo';CredentialName='key';Status='ExpiringSoon';DaysRemaining=5})
        }
        Send-SpnTeamsNotification -WebhookUrl 'https://example.test/webhook' -Summary $summary
        $payload=$script:capturedTeamsBody | ConvertFrom-Json
        $payload.attachments[0].content.type | Should -Be 'AdaptiveCard'
        $payload.attachments[0].content.body[0].text | Should -Match 'credential expiry'
    }
}
