# Azure SPN Secret Rotation Architecture

```mermaid
flowchart TB
  CFG[Sample policy and synthetic inventory] --> MOCK[Mock inventory and expiry evaluator]
  MOCK --> REPORT[CSV expiry report]
  MOCK --> AUDIT[Redacted JSONL audit events]
  MOCK --> LIFE[Mock rotation lifecycle]
  LIFE --> CREATE[Replacement credential simulated]
  CREATE --> STORE[Secure storage simulated]
  STORE --> VALIDATE[Validation simulated]
  VALIDATE --> OVERLAP[Overlap period]
  OVERLAP --> APPROVE[Explicit retirement approval]
  APPROVE --> DONE[Lifecycle completed]
  GRAPH[Microsoft Graph adapter] -->|Read-only credential metadata| NOTIFY[Live expiry notification entry point]
  NOTIFY --> EMAIL[Email summary]
  NOTIFY --> TEAMS[Teams Adaptive Card]
  KV[Key Vault adapter] -. SecureString storage primitive only .-> STORE
  CI[GitHub Actions and Pester] --> MOCK
  CI --> TESTS[Automated tests]
```

## Component boundaries

- The mock command is the default and uses synthetic identifiers. It does not contact Azure or send notifications.
- The Microsoft Graph adapter reads credential metadata. The live notification entry point sends expiry summaries only.
- The Key Vault adapter is a storage primitive that accepts a caller-supplied SecureString. It is not a complete rotation implementation.
- Live notifications require explicit workflow confirmation and a protected GitHub Environment.
- Live credential creation, token validation, end-to-end rotation, and deletion are not implemented.
