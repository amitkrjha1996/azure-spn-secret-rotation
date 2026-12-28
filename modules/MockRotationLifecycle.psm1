Set-StrictMode -Version Latest

function New-MockRotationState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][ValidateNotNullOrEmpty()][string]$OldCredentialId,
        [ValidateRange(1, 720)][int]$OverlapHours = 24
    )
    [pscustomobject]@{
        Mode = 'Mock'
        Status = 'Ready'
        OldCredentialId = $OldCredentialId
        OldCredentialStatus = 'Active'
        ReplacementCredentialId = $null
        ReplacementStored = $false
        ReplacementValidated = $false
        OverlapHours = $OverlapHours
        RetireAfterUtc = $null
        FailureReason = $null
        Events = [System.Collections.Generic.List[object]]::new()
    }
}

function Invoke-MockRotationLifecycle {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][psobject]$State,
        [Parameter(Mandatory)][datetimeoffset]$NowUtc,
        [switch]$FailStorage,
        [switch]$FailValidation,
        [switch]$ApproveRetirement
    )
    if ($State.Mode -ne 'Mock') { throw 'This lifecycle simulator accepts Mock state only.' }
    if ($State.OldCredentialStatus -eq 'Retired') { throw 'The old credential is already retired.' }
    if ($State.Status -eq 'Failed') { throw 'This rotation attempt failed. Start a new state to retry.' }

    if ($State.Status -eq 'Ready') {
        $State.ReplacementCredentialId = "$($State.OldCredentialId)-replacement"
        $State.Events.Add([pscustomobject]@{ Event = 'replacement_created'; AtUtc = $NowUtc.ToString('o') })
        if ($FailStorage) {
            $State.Status = 'Failed'
            $State.FailureReason = 'Replacement storage failed.'
            $State.Events.Add([pscustomobject]@{ Event = 'storage_failed'; AtUtc = $NowUtc.ToString('o') })
            return $State
        }
        $State.ReplacementStored = $true
        $State.Events.Add([pscustomobject]@{ Event = 'replacement_stored'; AtUtc = $NowUtc.ToString('o') })
        if ($FailValidation) {
            $State.Status = 'Failed'
            $State.FailureReason = 'Replacement validation failed.'
            $State.Events.Add([pscustomobject]@{ Event = 'validation_failed'; AtUtc = $NowUtc.ToString('o') })
            return $State
        }
        $State.ReplacementValidated = $true
        $State.RetireAfterUtc = $NowUtc.AddHours($State.OverlapHours)
        $State.Status = 'Overlap'
        $State.Events.Add([pscustomobject]@{ Event = 'replacement_validated'; AtUtc = $NowUtc.ToString('o') })
        $State.Events.Add([pscustomobject]@{ Event = 'overlap_started'; AtUtc = $NowUtc.ToString('o') })
    }

    if ($State.Status -eq 'Overlap') {
        if ($NowUtc -lt $State.RetireAfterUtc) {
            $State.Events.Add([pscustomobject]@{ Event = 'overlap_in_progress'; AtUtc = $NowUtc.ToString('o') })
            return $State
        }
        $State.Status = 'AwaitingApproval'
        $State.Events.Add([pscustomobject]@{ Event = 'overlap_completed'; AtUtc = $NowUtc.ToString('o') })
    }

    if ($State.Status -eq 'AwaitingApproval' -and $ApproveRetirement) {
        $State.OldCredentialStatus = 'Retired'
        $State.Status = 'Completed'
        $State.Events.Add([pscustomobject]@{ Event = 'old_credential_retired_after_approval'; AtUtc = $NowUtc.ToString('o') })
    }
    return $State
}

Export-ModuleMember -Function New-MockRotationState, Invoke-MockRotationLifecycle
