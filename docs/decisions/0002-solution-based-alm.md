# 0002. Ship everything in one solution with environment variables

**Status:** Accepted

## Context

Flows and apps built outside a solution are tied to one environment and one person. Moving them to test or prod means rebuilding or exporting by hand, and every SharePoint address is hard-coded into the actions.

## Decision

- Build the app and both flows inside one solution, `RequestIntakeApproval`, under a custom publisher prefix (`ria_`).
- Put every environment-specific value in an environment variable:

| Variable | Example |
|---|---|
| `ria_SiteUrl` | `https://contoso.sharepoint.com/sites/requests-dev` |
| `ria_RequestsList` | Requests list ID |
| `ria_RoutingList` | Approval Routing list ID |
| `ria_AdminEmail` | Admin mailbox or channel email for failure alerts |
| `ria_DefaultEscalationHours` | `48` |

- Use connection references for SharePoint, Forms, Approvals, Teams and Outlook, so each environment binds its own connections at import.
- Develop in a dev environment as an unmanaged solution. Deploy to test and prod only as a managed solution.
- Export, unpack and commit the solution to this repo after each change (`scripts/Export-Solution.ps1`), so every change shows up as a readable diff.

## Consequences

- The same managed package deploys to every environment. Only `deployment-settings.json` differs.
- Nobody edits prod directly. Managed solutions block unmanaged changes on top.
- Slightly more setup up front: the variables and connection references must exist before the first flow is built, or the flow ends up with hard-coded values that have to be swapped out later.
