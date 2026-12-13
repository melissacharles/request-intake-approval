# 0002. Ship everything in one solution with environment variables

**Status:** Accepted

## Context

Flows and apps built outside a solution are tied to one environment and one person. Moving them to test or prod means rebuilding or exporting by hand, and every SharePoint address is hard-coded into the actions.

## Decision

- Build the app and both flows inside one solution, `RequestIntakeApproval`, under a custom publisher prefix (`ria_`).
- Put every environment-specific value in an environment variable:

| Variable | Type | Example |
|---|---|---|
| `ria_SiteUrl` | Data source (SharePoint site) | `https://contoso.sharepoint.com/sites/requests-dev` |
| `ria_RequestsList` | Data source (SharePoint list) | Requests list ID |
| `ria_RoutingList` | Data source (SharePoint list) | Approval Routing list ID |
| `ria_AdminTeamId` | Text | ID of the Teams team that gets failure alerts |
| `ria_AdminChannelId` | Text | ID of the channel in that team, for example `19:...@thread.tacv2` |
| `ria_IntakeFormId` | Text | ID of that environment's request form |
| `ria_DefaultEscalationHours` | Decimal number | `48` |

- Only `ria_DefaultEscalationHours` has a default value in the solution. The others have a current value in Dev only, with "Export value" turned off, so Dev addresses never ship in the package. Each environment gets its values from its deployment settings file.
- Failure alerts post to a Teams channel, so the team and channel IDs are variables. I started with a single admin email variable and replaced it once alerts moved to Teams.
- The form ID is a variable because each environment has its own form, and a trigger can't be edited inside a managed solution.

- Use connection references for SharePoint, Forms, Approvals, Teams and Outlook, so each environment binds its own connections at import.
- Develop in a dev environment as an unmanaged solution. Deploy to test and prod only as a managed solution.
- Export, unpack and commit the solution to this repo after each change (`scripts/Export-Solution.ps1`), so every change shows up as a readable diff.

## Consequences

- The same managed package deploys to every environment. Only `deployment-settings.json` differs.
- Nobody edits prod directly. Managed solutions block unmanaged changes on top.
- Slightly more setup up front: the variables and connection references must exist before the first flow is built, or the flow ends up with hard-coded values that have to be swapped out later.
