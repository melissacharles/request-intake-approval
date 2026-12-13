# Architecture

## Components

```mermaid
flowchart LR
    R[Requester] -->|submits| F[Microsoft Forms<br/>Request form]
    F -->|new response| P1[Flow: Intake - New Request]
    P1 -->|create item| L[(SharePoint<br/>Requests list)]
    P1 -->|look up chain| C[(SharePoint<br/>Approval Routing list)]
    P1 -->|one call per stage| P2[Child flow: Approval - Run Stage]
    P2 -->|approval email| T[Outlook<br/>approval email]
    A[Approver] -->|approve / reject| T
    P2 -->|update status| L
    P1 -->|confirmation and outcome| O[Outlook]
    R -->|checks status, cancels| APP[Power Apps<br/>My Requests]
    APP --> L
    P1 -. on failure, including a failed stage .-> ADM[Teams admin channel]
```

Everything except the Form and the SharePoint site lives in one solution: the canvas app, both flows, the environment variables and the connection references.

## Request journey

One request from submission to decision, including the escalation and no-route paths.

```mermaid
sequenceDiagram
    actor Req as Requester
    participant Form as Microsoft Forms
    participant Intake as Intake flow
    participant SP as SharePoint lists
    participant Stage as Approval stage flow
    actor Appr as Approver
    actor Backup as Backup approver
    participant Admin as Teams Alerts channel

    Req->>Form: Submit request
    Form->>Intake: New response
    Intake->>SP: Create item as Submitted
    Intake->>SP: Read routing rows for type and department
    alt No routing row matches
        Intake->>SP: Mark Error
        Intake->>Admin: Alert with reason and run link
    else Route found
        Intake->>SP: Mark Pending Approval
        Intake->>Req: Confirmation email with request number
        loop Each stage, in order
            Intake->>Stage: Run stage
            Stage->>Appr: Approval email
            alt Approver answers in time
                Appr->>Stage: Approve or Reject
            else No answer within EscalationHours
                Stage->>SP: Mark Escalated
                Stage->>Backup: Approval email
                Backup->>Stage: Approve or Reject
            end
            Stage->>SP: Append to approval history
            Stage->>Intake: Outcome
        end
        Note over Intake: A rejection or a cancel ends the loop early
        Intake->>SP: Mark Approved or Rejected
        Intake->>Req: Outcome email
    end
    Req->>SP: Check status or cancel in the My Requests app
```

## Request lifecycle

```mermaid
stateDiagram-v2
    [*] --> Submitted
    Submitted --> PendingApproval: routing found
    Submitted --> Error: no route or flow failure
    PendingApproval --> PendingApproval: stage approved, next stage
    PendingApproval --> Escalated: no decision before timeout
    Escalated --> PendingApproval: backup decides
    PendingApproval --> Approved: last stage approved
    PendingApproval --> Rejected: any stage rejected
    PendingApproval --> Cancelled: requester cancels
    Escalated --> Cancelled: requester cancels
    Approved --> Completed: fulfilled, set by hand
    Error --> [*]: admin resubmits, which creates a new request
```

## Why it's split this way

- **Forms in front.** Anyone can submit with no license and no training. The app is only for checking status, which keeps it small. See [ADR 0004](decisions/0004-forms-for-intake.md).
- **One child flow per approval stage.** The parent flow handles intake and the overall outcome. The child flow handles one stage: send, wait, escalate, record. Changing how a stage behaves means editing one flow, and every request type picks it up.
- **Routing in a list, not in the flow.** Approvers change often. Keeping them in a list means a business owner can maintain routing without touching a flow. See [ADR 0003](decisions/0003-config-driven-routing.md).
- **Environment variables for every address.** Site URL, list names and the admin channel are all variables, so the same managed solution deploys to dev, test and prod. See [ADR 0002](decisions/0002-solution-based-alm.md).

## Security

| Who | Access |
|---|---|
| Requesters | Submit through the Form. Edit access to the Requests list, because the app's Cancel button updates the item with the requester's own connection. The app filters to their own requests, but SharePoint itself doesn't. |
| Approvers | Answer from the approval email. No direct list edit rights needed. |
| Business owner | Edit rights on the Approval Routing list only. |
| Admins | Full control of the site, owners of the flows. |

Flows run under one connection owner. In production that should be a dedicated service account, not a named employee, so approvals keep working when people leave.

DLP: the solution uses only standard Microsoft 365 connectors (SharePoint, Forms, Approvals, Teams, Office 365 Outlook) and no HTTP or custom connectors. In a tenant with a DLP policy, all five need to be in the same data group. My dev tenant has no DLP policy, so I haven't tested this against one.
