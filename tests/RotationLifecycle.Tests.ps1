BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    Import-Module (Join-Path $root 'modules/MockRotationLifecycle.psm1') -Force
}
Describe 'Mock rotation lifecycle' {
    BeforeEach {
        $script:start = [datetimeoffset]'2026-01-01T00:00:00Z'
        $script:state = New-MockRotationState -OldCredentialId 'sample-old-key' -OverlapHours 24
    }
    It 'stores and validates replacement before starting overlap' {
        $result = Invoke-MockRotationLifecycle -State $state -NowUtc $start
        $result.Status | Should -Be 'Overlap'
        $result.ReplacementStored | Should -BeTrue
        $result.ReplacementValidated | Should -BeTrue
        $result.OldCredentialStatus | Should -Be 'Active'
        $result.RetireAfterUtc | Should -Be $start.AddHours(24)
    }
    It 'preserves the old credential when replacement storage fails' {
        $result = Invoke-MockRotationLifecycle -State $state -NowUtc $start -FailStorage
        $result.Status | Should -Be 'Failed'
        $result.OldCredentialStatus | Should -Be 'Active'
        $result.ReplacementStored | Should -BeFalse
    }
    It 'preserves the old credential when replacement validation fails' {
        $result = Invoke-MockRotationLifecycle -State $state -NowUtc $start -FailValidation
        $result.Status | Should -Be 'Failed'
        $result.ReplacementStored | Should -BeTrue
        $result.ReplacementValidated | Should -BeFalse
        $result.OldCredentialStatus | Should -Be 'Active'
    }
    It 'does not retire the old credential before the overlap ends' {
        $null = Invoke-MockRotationLifecycle -State $state -NowUtc $start
        $result = Invoke-MockRotationLifecycle -State $state -NowUtc $start.AddHours(23) -ApproveRetirement
        $result.Status | Should -Be 'Overlap'
        $result.OldCredentialStatus | Should -Be 'Active'
    }
    It 'requires explicit approval after overlap before retiring the old credential' {
        $null = Invoke-MockRotationLifecycle -State $state -NowUtc $start
        $result = Invoke-MockRotationLifecycle -State $state -NowUtc $start.AddHours(24)
        $result.Status | Should -Be 'AwaitingApproval'
        $result.OldCredentialStatus | Should -Be 'Active'
        $result = Invoke-MockRotationLifecycle -State $state -NowUtc $start.AddHours(25) -ApproveRetirement
        $result.Status | Should -Be 'Completed'
        $result.OldCredentialStatus | Should -Be 'Retired'
    }
    It 'does not include any secret value in lifecycle state or events' {
        $result = Invoke-MockRotationLifecycle -State $state -NowUtc $start
        ($result | ConvertTo-Json -Depth 8) | Should -Not -Match 'clientSecret|passwordValue|secretText'
    }
}
