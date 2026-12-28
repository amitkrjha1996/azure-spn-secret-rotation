BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    Import-Module (Join-Path $root 'modules/MockNotifications.psm1') -Force
}
Describe 'Mock email and Teams notification previews' {
    It 'creates an email preview, Teams adaptive card, and delivery status without sending' {
        $report = @(
            [pscustomobject]@{ ApplicationName='sample-api'; CredentialId='sample-key-a'; DaysRemaining=5; Status='ExpiringSoon' },
            [pscustomobject]@{ ApplicationName='sample-worker'; CredentialId='sample-key-b'; DaysRemaining=-2; Status='Expired' },
            [pscustomobject]@{ ApplicationName='sample-reporting'; CredentialId='sample-key-c'; DaysRemaining=90; Status='Healthy' }
        )
        $out = Join-Path $TestDrive 'notifications'
        $result = New-MockNotificationBundle -Report $report -OutputPath $out -GeneratedAtUtc ([datetimeoffset]'2026-01-01T00:00:00Z')
        Test-Path $result.EmailPreviewPath | Should -BeTrue
        Test-Path $result.TeamsPreviewPath | Should -BeTrue
        Test-Path $result.DeliveryStatusPath | Should -BeTrue
        $result.AlertCount | Should -Be 2
        $result.DeliveryMode | Should -Be 'PreviewOnly'
        $email = Get-Content $result.EmailPreviewPath -Raw
        $email | Should -Match 'No email was sent'
        $email | Should -Match 'sample-api'
        $card = Get-Content $result.TeamsPreviewPath -Raw | ConvertFrom-Json
        $card.attachments[0].content.type | Should -Be 'AdaptiveCard'
        $card.attachments[0].content.body[0].text | Should -Match 'MOCK'
        $delivery = Get-Content $result.DeliveryStatusPath -Raw | ConvertFrom-Json
        $delivery.email | Should -Be 'preview_only_not_sent'
        $delivery.teams | Should -Be 'preview_only_not_sent'
        $delivery.credentialValuesIncluded | Should -BeFalse
    }
    It 'does not include secret values or send credentials to a destination' {
        $report = @([pscustomobject]@{ ApplicationName='sample-api'; CredentialId='sample-key-a'; DaysRemaining=5; Status='ExpiringSoon' })
        $out = Join-Path $TestDrive 'safe'
        $result = New-MockNotificationBundle -Report $report -OutputPath $out
        $all = (Get-Content $result.EmailPreviewPath -Raw) + (Get-Content $result.TeamsPreviewPath -Raw) + (Get-Content $result.DeliveryStatusPath -Raw)
        $all | Should -Not -Match 'clientSecret|passwordValue|secretText'
        $all | Should -Not -Match 'https://.*(webhook|outlook)'
    }
    It 'creates a no-alert summary when all credentials are healthy' {
        $report = @([pscustomobject]@{ ApplicationName='sample-api'; CredentialId='sample-key-a'; DaysRemaining=90; Status='Healthy' })
        $result = New-MockNotificationBundle -Report $report -OutputPath (Join-Path $TestDrive 'healthy')
        $result.AlertCount | Should -Be 0
        (Get-Content $result.EmailPreviewPath -Raw) | Should -Match 'None'
    }
}
