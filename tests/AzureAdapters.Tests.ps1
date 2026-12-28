BeforeAll {
    $root = Split-Path $PSScriptRoot -Parent
    Import-Module (Join-Path $root 'modules/AzureGraphAdapter.psm1') -Force
    Import-Module (Join-Path $root 'modules/AzureKeyVaultAdapter.psm1') -Force
}
Describe 'Azure adapter safety contracts' {
    It 'exports the intended Graph and Key Vault adapter functions' {
        (Get-Command Get-SpnGraphInventory -ErrorAction Stop).Name | Should -Be 'Get-SpnGraphInventory'
        (Get-Command Save-SpnSecretToKeyVault -ErrorAction Stop).Name | Should -Be 'Save-SpnSecretToKeyVault'
    }
    It 'rejects a Key Vault secret name outside the supported format' {
        $secure = ConvertTo-SecureString 'synthetic-test-value' -AsPlainText -Force
        { Save-SpnSecretToKeyVault -VaultName 'sample-vault' -SecretName 'bad/name' -SecretValue $secure -WhatIf } | Should -Throw
    }
    It 'keeps credential values out of the Graph inventory output' {
        $source = Get-Content (Join-Path $root 'modules/AzureGraphAdapter.psm1') -Raw
        $source | Should -Match 'CredentialValue = \$null'
        $source | Should -Not -Match 'SecretText'
    }
    It 'keeps the main entry point mock-only' {
        $entry = Get-Content (Join-Path $root 'scripts/Invoke-SpnRotation.ps1') -Raw
        $entry | Should -Match "ValidateSet\('Mock'\)"
    }
}
