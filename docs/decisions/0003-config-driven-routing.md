# 0003. Config-driven approval routing with timeout escalation

**Status:** Accepted

## Context

The simplest approach is to put a Switch on request type in the flow, with approver emails typed into each branch. That works for the first version and breaks down quickly:

- Every approver change becomes a flow edit and a redeploy.
- Different departments need different chains for the same request type.
- When an approver is on leave, requests sit until someone notices.

## Decision

- Approval chains live in the **Approval Routing** list: one row per stage, keyed by request type and department, with `Any` as the fallback department.
- Each stage has a primary and a backup approver and an `EscalationHours` value.
- The child flow waits for the primary approver until the timeout, then reassigns to the backup and marks the request `Escalated`.
- If no routing row matches, the request goes to `Error` and admins are alerted. It is never auto-approved.

## Consequences

- Business owners maintain routing themselves, with no flow changes.
- New request types need a new choice value plus routing rows, and nothing else.
- Routing mistakes surface as alerts instead of silent auto-approvals.
- The Routing list becomes important configuration, so only the business owner and admins should be able to edit it. The provisioning script turns on version history. Permissions are set per environment and aren't scripted.
