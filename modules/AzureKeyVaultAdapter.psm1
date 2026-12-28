Set-StrictMode -Version Latest

function Save-SpnSecretToKeyVault {
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    param(
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$VaultName,
        [Parameter(Mandatory)][ValidatePattern('^[A-Za-z0-9-]{1,127}$')][string]$SecretName,
        [Parameter(Mandatory)][securestring]$SecretValue,
        [hashtable]$Tags = @{}
    )
    if (-not (Get-Command Set-AzKeyVaultSecret -ErrorAction SilentlyContinue)) {
        throw "Az.KeyVault is required. Install it with: Install-Module Az.KeyVault -Scope CurrentUser"
    }
    if ($SecretValue.Length -eq 0) { throw "Refusing to store an empty secret." }

    $safeTags = @{}
    foreach ($key in $Tags.Keys) {
        if ($key -match 'secret|password|token|credential.?value') {
            throw "Tag names must not imply or contain secret material."
        }
        $safeTags[[string]$key] = [string]$Tags[$key]
    }
    $target = "$VaultName/$SecretName"
    if ($PSCmdlet.ShouldProcess($target, 'Create a new Key Vault secret version')) {
        $result = Set-AzKeyVaultSecret -VaultName $VaultName -Name $SecretName -SecretValue $SecretValue -Tag $safeTags -ErrorAction Stop
        [pscustomobject]@{
            VaultName = $VaultName
            SecretName = $SecretName
            Version = $result.Version
            Id = $result.Id
            Enabled = $result.Attributes.Enabled
        }
    }
}
Export-ModuleMember -Function Save-SpnSecretToKeyVault
