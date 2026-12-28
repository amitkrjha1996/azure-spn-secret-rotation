# Security guidance

## Current implementation
Mock mode uses synthetic application names and credential identifiers. It does not authenticate to Azure, create credentials, store secrets, or delete credentials.

The optional Graph adapter reads credential metadata only and never returns password values. The optional Key Vault adapter accepts a SecureString, writes a new secret version, supports -WhatIf, and returns metadata only. Neither adapter is called by the mock entry point or GitHub Actions workflow.

## Before enabling end-to-end rotation
- Use a dedicated non-production tenant and test applications.
- Apply least-privilege Microsoft Graph permissions and obtain consent only when required.
- Prefer workload identity federation/OIDC or managed identity over long-lived client secrets.
- Restrict Key Vault permissions to the minimum required operations.
- Never log, print, export, or commit credential values.
- Treat reports and audit logs as potentially sensitive metadata.
- Validate replacement credentials by acquiring a token before retiring previous credentials.
- Enforce an approved overlap period and explicit deletion approval.
- Add idempotency, retry limits, throttling handling, and rollback procedures.
- Review audit access and rotate the automation identity independently.

The repository does not implement end-to-end credential creation, token validation, old-credential deletion, or automatic live rotation. The live notification module reads tenant application credential metadata and sends expiry summaries only. It requires Microsoft Graph Application.Read.All and, for email, Mail.Send application permissions. Restrict the app's mailbox access with Exchange application RBAC or an approved equivalent. Keep its client secret and Teams workflow URL in the protected GitHub Environment only. Require environment reviewers and explicit workflow confirmation before live delivery. Do not treat the notification module or adapter primitives as a production-ready rotation service.

Never commit .env files, token caches, certificates, PFX files, private keys, tenant exports, or real application inventories. Deleting an exposed value in a later commit does not remove it from Git history.

If a credential is exposed, revoke it immediately, investigate access logs, rotate dependent credentials, and follow your incident response process.
