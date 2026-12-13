# Flow design

Two cloud flows, both inside the solution.

## Intake - New Request

**Trigger:** Microsoft Forms, *When a new response is submitted*, on the form in `ria_IntakeFormId`.

```
Build link to this run                        used for FlowRunUrl and the admin alert

Try (Scope)
  Get response details
  Look up requester name                      SharePoint ensureuser, so RequesterName is the display name
  Create request item                         Status = Submitted, FlowRunUrl = this run
  Get routing rows for request type           filter: Active, RequestType, Department in (dept, 'Any'), order by Stage
  Keep department specific rows
  List department specific stages
  Keep Any rows without a department override
  Build the approval chain                    union of the two, sorted by Stage
  Check a route was found
    if empty: Fail because no routing rows match
  Set status to Pending Approval              TotalStages
  Send confirmation email to requester

  Apply to each stage (sequential, concurrency 1)
    Run child flow: Approval - Run Stage
    If outcome = Rejected -> set Status = Rejected, stop loop
    If outcome = Cancelled -> stop loop

  If every stage approved -> Status = Approved, DecisionOn = now
  Send outcome email to requester

Catch (Scope, runs after Try has failed or timed out)
  Find the failed action                      filters result('Try') for the failed step
  Check a request item was created
    if yes: Mark request as Error
  Post alert to admin channel                 request ID, failed action, error, link to this run
  End run as failed                           so the run shows red in run history
```

Notes:
- The loop runs one stage at a time. Concurrency on *Apply to each* is set to 1 so stage 2 never starts before stage 1 is decided.
- Every update writes `FlowRunUrl`, so an admin can open the exact run from the list item.
- Power Automate has no throw action. `Fail because no routing rows match` is a Compose that converts a sentence to a number, which always fails, so the request lands in Catch with that sentence as the error.
- Update item needs the list's required columns on every call, so each update passes Title, RequestType, Department and RequesterEmail through from `Create request item`.
- Form answers are read by question ID (the `r...` keys in the response), not by question text.

## Approval - Run Stage (child flow)

**Trigger:** *Manually trigger a flow* (child flow), inputs: request ID, stage, approver, backup approver, escalation hours.

```
Check the request is still Pending Approval   if cancelled, return Cancelled
Update item: CurrentStage, CurrentApproverEmail

Start and wait for an approval (Approve/Reject - First to respond)
  assigned to: primary approver
  timeout: PT{EscalationHours}H                set in the action's settings

If the approval timed out
  Update item: Status = Escalated
  Start and wait for an approval
    assigned to: backup approver
    details note that the primary didn't respond

Append to ApprovalHistory: stage, approver, outcome, comments, time
Respond to the parent flow: outcome, approver, comments
```

## Error handling

- **Try/Catch scopes in both flows.** The Catch scope uses *Configure run after* set to *has failed* and *has timed out*. A failure never leaves a request stuck in `Submitted` with nobody told.
- **Retries.** SharePoint and Outlook actions use the default exponential retry policy, which covers throttling (429) without custom logic.
- **Timeout ceiling.** A flow run can last at most 30 days. Escalation hours plus the backup's wait stay well under that. If both people ignore a request, the run fails into Catch and the admin channel picks it up.

## Naming

- Flows: `<Area> - <What it does>`, for example `Intake - New Request`.
- Actions: renamed to say what they do, for example `Get routing rows for request type`, so the run history reads as plain steps.
