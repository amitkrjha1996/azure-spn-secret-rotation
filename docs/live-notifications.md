# Live notification setup

Mock mode remains the default and does not need Azure or Microsoft 365 credentials. Live notification mode reads Microsoft Entra application password-credential metadata from Microsoft Graph and sends an expiry summary to one or both configured channels. It does not create, rotate, validate, or delete credentials.

## 1. Create a Microsoft Entra application

In the Microsoft Entra admin center, create a dedicated app registration for this monitor. Add Microsoft Graph **Application** permissions:

- `Application.Read.All` to read application credential metadata.
- `Mail.Send` only if you want email notifications.

Grant tenant admin consent. Use a dedicated app identity and follow your organization's credential policy. This implementation uses a client secret stored only in GitHub Environment secrets. Rotate that secret regularly. For a production deployment, prefer workload identity federation when the repository and tenant setup support it.

For email, configure a sender mailbox and restrict the app's mailbox access with Exchange application RBAC or your organization's approved equivalent. Do not grant broad mailbox access without review.

## 2. Create a Teams Workflows webhook (optional)

In the target Teams channel, create a Workflows flow using the webhook request trigger and the action to post an Adaptive Card to the channel. Copy the generated HTTPS webhook URL and store it as a GitHub Environment secret. Treat the URL as a password. The flow must accept the standard Teams message payload with an Adaptive Card attachment.

You can configure Teams only, email only, or both. Graph credentials are required in all cases because the report is read from Microsoft Graph.

## 3. Protect the GitHub Environment

In the repository, open **Settings → Environments** and create an environment named exactly:

`notifications-live`

Enable required reviewers and prevent self-review if your GitHub plan and repository settings support it. Add the following as **environment secrets**, not repository files or workflow literals:

| Secret name | Purpose |
|---|---|
| `SPN_GRAPH_TENANT_ID` | Microsoft Entra tenant ID |
| `SPN_GRAPH_CLIENT_ID` | App registration client ID |
| `SPN_GRAPH_CLIENT_SECRET` | App registration client secret |
| `SPN_NOTIFICATION_FROM` | Sender mailbox UPN (optional, required with recipient) |
| `SPN_NOTIFICATION_TO` | Recipient mailbox address (optional, required with sender) |
| `SPN_TEAMS_WEBHOOK_URL` | Teams Workflows webhook URL (optional) |

Configure at least one delivery channel: both sender and recipient for email, or a Teams webhook URL. Never put these values in `config/`, scripts, test fixtures, issues, or commit history.

## 4. Run with explicit confirmation

Open **Actions → PowerShell CI → Run workflow**:

1. Choose `Live` for `notification_mode`.
2. Enter exactly `SEND_LIVE_NOTIFICATIONS` in `confirm_live_delivery`.
3. Start the workflow.
4. The live job waits for approval from the `notifications-live` environment reviewers before it can access the environment secrets.

If the confirmation phrase is absent or incorrect, the live job is skipped. Push and pull-request workflows never send live notifications. The normal test job always runs first.

## 5. What the live job does

- Authenticates to Microsoft Graph using the app registration.
- Reads application password-credential metadata using `Application.Read.All`, including pagination.
- Calculates expired and expiring-soon status (30-day default).
- Sends an email through Graph and/or a Teams Adaptive Card.
- Prints only aggregate counts and channel names. Tokens and webhook URLs are not written to logs.

The workflow reads tenant-wide application metadata, so use the least-privileged dedicated app, restrict mailbox access, and get security approval before enabling it. Notification messages include application names, credential display names, expiry dates, and remaining days. Do not route them to public channels or external recipients.

This is **notification-only**. It does not access Key Vault, expose credential values, rotate secrets, or delete old credentials. The separate mock lifecycle simulator is not a live rotation engine.

## Local execution

With the same environment variables set securely in your local shell, run:

    pwsh -NoProfile -File ./scripts/Send-SpnLiveNotifications.ps1 -WarningDays 30

Avoid setting secrets directly in shell history. Prefer your organization's approved secret manager or secure environment injection.

## Troubleshooting

- Authentication errors: verify tenant ID, client ID, client secret, and tenant admin consent.
- Inventory errors: verify `Application.Read.All` is an **Application** permission and the app can read applications.
- Email errors: verify `Mail.Send` admin consent, sender mailbox, recipient address, and Exchange mailbox scoping.
- Teams errors: verify the workflow is enabled, its trigger URL is current, and it accepts Adaptive Card message payloads.
- No notification channel: configure a Teams webhook or both sender and recipient.
