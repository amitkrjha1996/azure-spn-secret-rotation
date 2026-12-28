# Architecture

The starter release contains a JSON policy, synthetic inventory, expiry evaluator, CSV report writer, and redacted JSONL audit writer. GitHub Actions runs the Pester suite and mock demonstration.

Data flow:

    Sample config -> Mock inventory -> Expiry evaluator -> CSV report
                                              |
                                              +-> JSONL audit event

## Rotation lifecycle simulator

The isolated MockRotationLifecycle module models these states:

    Ready -> Replacement created -> Stored -> Validated -> Overlap
                                                           |
                                                           v
                                                Awaiting approval
                                                           |
                                                           v
                                                       Completed

Storage or validation failure transitions to Failed while the old credential remains Active. The old credential is retired only after the configured overlap period has elapsed and explicit approval is supplied. The simulator uses synthetic IDs and a caller-supplied clock for deterministic tests.

Future adapters are intentionally separated: Microsoft Graph for metadata inventory and Azure Key Vault for approved secret storage. The Graph adapter is read-only; the Key Vault adapter is a storage primitive only.

The current release does not perform live credential creation, token validation, rotation, or deletion. The lifecycle simulator does not call Azure and is not evidence of a live tenant integration.
