# Security guidance

## Current implementation
Mock mode uses synthetic application names and credential identifiers. It does not authenticate to Azure, create credentials, store secrets, or delete credentials.

## Before adding live adapters
- Use a dedicated non-production tenant and test applications.
- Apply least-privilege Microsoft Graph permissions and obtain consent only when required.
- Prefer workload identity federation/OIDC over long-lived client secrets.
- Restrict Key Vault permissions to the minimum required operations.
- Never log, print, export, or commit credential values.
- Treat reports and audit logs as potentially sensitive metadata.
- Validate replacement credentials before retiring previous credentials.
- Enforce an approved overlap period and explicit deletion approval.
- Add idempotency, retry limits, throttling handling, and rollback procedures.
- Review audit access and rotate the automation identity independently.

Never commit .env files, token caches, certificates, PFX files, private keys, tenant exports, or real application inventories. Deleting an exposed value in a later commit does not remove it from Git history.

If a credential is exposed, revoke it immediately, investigate access logs, rotate dependent credentials, and follow your incident response process.