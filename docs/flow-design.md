# Flow design

Two cloud flows, both inside the solution.

## Intake - New Request

**Trigger:** Microsoft Forms, *When a new response is submitted*.

```
Try (Scope)
  Get response details
  Create item in Requests            Status = Submitted, FlowRunUrl = this run
  Get items from Approval Routing    filter: Active, RequestType, Department in (dept, 'Any')
  Build the approval chain           dedupe by Stage, department row wins over 'Any'
  If chain is empty -> throw          handled by Catch
  Update item                        Status = Pending Approval, TotalStages
  Send confirmation email to requester

  Apply to each stage (sequential, concurrency 1)
    Run child flow: Approval - Run Stage
    If outcome = Rejected -> set Status = Rejected, stop loop
    If outcome = Cancelled -> stop loop

  If every stage approved -> Status = Approved, DecisionOn = now
  Send outcome email to requester

Catch (Scope, runs after Try has failed or timed out)
  Update item: Status = Error
  Post to admin channel: request ID, failed action, link to this run
  Terminate as Failed                 so the run shows red in run history
```

Notes:
- The loop runs one stage at a time. Concurrency on *Apply to each* is set to 1 so stage 2 never starts before stage 1 is decided.
- Every update writes `FlowRunUrl`, so an admin can open the exact run from the list item.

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
