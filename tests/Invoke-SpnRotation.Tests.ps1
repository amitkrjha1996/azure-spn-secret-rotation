BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    $scriptPath = Join-Path $root 'scripts/Invoke-SpnRotation.ps1'
    $configPath = Join-Path $root 'config/sample-config.json'
}
Describe 'Invoke-SpnRotation mock mode' {
    It 'creates a report and audit log without Azure credentials' {
        $out = Join-Path $TestDrive 'out'
        & $scriptPath -Mode Mock -ConfigPath $configPath -OutputPath $out
        (Test-Path (Join-Path $out 'expiry-report.csv')) | Should -BeTrue
        (Test-Path (Join-Path $out 'audit.jsonl')) | Should -BeTrue
        $rows = Import-Csv (Join-Path $out 'expiry-report.csv')
        $rows.Count | Should -Be 3
        ($rows | Where-Object Status -eq 'ExpiringSoon').Count | Should -BeGreaterThan 0
    }
    It 'rejects live mode' {
        { & $scriptPath -Mode Live -ConfigPath $configPath -OutputPath (Join-Path $TestDrive 'live') } | Should -Throw
    }
    It 'does not include credential values in reports' {
        $out = Join-Path $TestDrive 'safe'
        & $scriptPath -Mode Mock -ConfigPath $configPath -OutputPath $out
        $content = Get-Content (Join-Path $out 'expiry-report.csv') -Raw
        $content | Should -Not -Match 'password|secretValue|clientSecret'
    }
}