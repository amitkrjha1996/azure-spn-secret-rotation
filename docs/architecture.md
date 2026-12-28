# Architecture

The starter release contains a JSON policy, synthetic inventory, expiry evaluator, CSV report writer, and redacted JSONL audit writer. GitHub Actions runs the Pester suite and mock demonstration.

Data flow:

    Sample config -> Mock inventory -> Expiry evaluator -> CSV report
                                              |
                                              +-> JSONL audit event

Future adapters are intentionally separated: Microsoft Graph for metadata inventory, Azure Key Vault for approved secret storage, and email/Teams for notifications.

A future live rotation lifecycle must create a replacement, persist it securely, validate it, wait through an approved overlap period, and retire the previous credential only after explicit approval. Any failed stage stops the process and preserves the existing credential.

The current release does not connect to Microsoft Graph or Azure Key Vault and cannot create, rotate, or delete credentials.