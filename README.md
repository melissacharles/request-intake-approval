# Request Intake & Approval Platform

A reusable intake-and-approval pattern built on Microsoft Power Platform and SharePoint Online. Employees submit a request through Microsoft Forms, approvals are routed by email to approvers picked by request type and department, every request is tracked in SharePoint, and requesters check status in a Power Apps canvas app.

I built this as a portfolio project, modeled on intake and approval work I did in a previous role. All data here is sample data.

```mermaid
flowchart LR
    R[Requester] --> F[Microsoft Forms]
    F --> P1[Intake flow]
    P1 --> L[(Requests list)]
    P1 --> C[(Approval Routing list)]
    P1 --> P2[Approval stage child flow]
    P2 --> T[Approval email]
    P2 --> L
    R --> APP[My Requests app]
    APP --> L
```

More detail in [docs/architecture.md](docs/architecture.md).

## What it does

- **Intake:** a Microsoft Forms request form, so anyone in the tenant can submit without a Power Apps license or training.
- **Routing:** approvers come from a configuration list, not from the flow. Adding a department or changing an approver is a list edit, not a code change.
- **Multi-stage approvals:** approvers answer from an approval email. Each stage waits for a decision, escalates to a backup approver after a set number of hours, and records who decided and when.
- **Tracking:** one SharePoint list holds every request and its current status, approver and stage.
- **Status app:** a canvas app where requesters see their own requests, open details and cancel a request that hasn't been decided.
- **Error handling:** the intake flow runs inside a Try/Catch scope, and a failed approval stage fails into the same Catch. A failure marks the request as `Error` and posts the reason and the run link to an admin channel, so nothing fails silently.

## Tech

| Area | Used |
|---|---|
| Front end | Microsoft Forms, Power Apps (canvas) |
| Automation | Power Automate (cloud flows, child flow, Approvals connector) |
| Data | SharePoint Online lists |
| Notifications | Microsoft Teams, Outlook |
| ALM | Solutions, environment variables, connection references, Power Platform CLI |
| Provisioning | PnP PowerShell |
| CI | GitHub Actions workflow for the solution checker (written, not yet run) |

## Repo layout

```
docs/
  architecture.md        components and request lifecycle
  data-model.md          SharePoint lists, columns and indexes
  flow-design.md         flow logic, escalation and error handling
  deployment.md          dev to test to prod with the Power Platform CLI
  runbook.md             admin tasks and troubleshooting
  user-guide.md          for requesters and approvers
  decisions/             architecture decision records
scripts/
  Provision-SharePoint.ps1   creates the lists, columns, indexes and sample approvers
  Export-Solution.ps1        exports and unpacks the solution for source control
  Import-Solution.ps1        imports the managed solution with deployment settings
solution/
  src/                       unpacked solution source
  canvas-src/                the app's screens as .pa.yaml, copied out for review
  deployment-settings.template.json
.github/workflows/
  solution-check.yml         runs the solution checker on demand
```

## Design decisions

| # | Decision |
|---|---|
| [0001](docs/decisions/0001-sharepoint-over-dataverse.md) | SharePoint lists instead of Dataverse for the data layer |
| [0002](docs/decisions/0002-solution-based-alm.md) | Everything ships inside one solution with environment variables and connection references |
| [0003](docs/decisions/0003-config-driven-routing.md) | Approval routing is driven by a configuration list, with timeout escalation |
| [0004](docs/decisions/0004-forms-for-intake.md) | Microsoft Forms for intake, Power Apps for status |

## Getting started

1. Create a SharePoint site for the demo and run `scripts/Provision-SharePoint.ps1` against it.
2. Import the solution into a developer environment (see [deployment.md](docs/deployment.md)).
3. Set the environment variables to your site and lists, and fix up the connection references.
4. Turn on the flows, share the app, and submit a test request.

## Screenshots

| | |
|---|---|
| Request form | ![Form](docs/images/form.png) |
| Approval email | ![Approval email](docs/images/approval-email.png) |
| Status app | ![App](docs/images/status-app.png) |
| Request detail with approval history | ![Request detail](docs/images/request-detail.png) |
| Approval Routing list | ![Routing list](docs/images/routing-list.png) |
| Failure alert in Teams | ![Failure alert](docs/images/failure-alert.png) |
| Intake flow | ![Flow](docs/images/intake-flow.png) |

## Known limits

- SharePoint has no row-level security. The app uses each requester's own connection, and the Cancel button writes to the list, so requesters need edit rights on the Requests list. That means they could open the list in SharePoint and see or change other people's requests. This pattern fits internal, low-sensitivity requests. Sensitive requests should move to Dataverse (see [ADR 0001](docs/decisions/0001-sharepoint-over-dataverse.md)).
- Approvals run under the flow owner's connection. In production this should be a service account, not a person.
- I've built and tested the Dev environment only. The Test and Prod steps in [deployment.md](docs/deployment.md) and the solution checker workflow haven't been run yet.

## License

MIT
