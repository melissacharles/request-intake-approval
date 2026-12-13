# Flow design

Two cloud flows, both inside the solution.

## Intake - New Request

**Trigger:** Microsoft Forms, *When a new response is submitted*, on the form in `ria_IntakeFormId`.

```
Build link to this run                        used for FlowRunUrl and the admin alert
Initialize request outcome / last decision / failure reason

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
    if empty: Record no route as the failure reason
              Fail because no routing rows match
  Set status to Pending Approval              TotalStages
  Send confirmation email to requester

  Apply to each stage (sequential, concurrency 1)
    Run child flow: Approval - Run Stage
    Check the stage returned a decision       if not: record the reason and fail
    If outcome = Rejected -> set Status = Rejected, stop loop
    If outcome = Cancelled -> stop loop

  If every stage approved -> Status = Approved, DecisionOn = now
  Send outcome email to requester

Catch (Scope, runs after Try has failed or timed out)
  Find the failed action                      filters result('Try') for the failed step
  Work out the failure reason                 the recorded reason, or the failed action's error
  Check a request item was created
    if yes: Mark request as Error
  Post alert to admin channel                 request ID, failed action, reason, link to this run
  End run as failed                           so the run shows red in run history
```

Notes:
- The loop runs one stage at a time. Concurrency on *Apply to each* is set to 1 so stage 2 never starts before stage 1 is decided.
- Every update writes `FlowRunUrl`, so an admin can open the exact run from the list item.
- Power Automate has no throw action. Where the flow fails on purpose, it first sets the `FailureReason` variable, then runs a Compose that converts that text to a number. The conversion always fails, so the request lands in Catch.
- `result('Try')` only returns the actions directly inside Try, not ones nested in a condition, and the conversion error doesn't include the text anyway. So Catch reads the reason from `FailureReason` when it's set. For a missing route the alert shows the failed action `Check_a_route_was_found` and "Reason: No active routing row for this request type and department". For any other failure the reason is the failed action's error message.
- Update item needs the list's required columns on every call, so each update passes Title, RequestType, Department and RequesterEmail through from `Create request item`.
- Form answers are read by question ID (the `r...` keys in the response), not by question text.

## Approval - Run Stage (child flow)

**Trigger:** *Manually trigger a flow* (child flow), inputs: RequestId, Stage, ApproverEmail, BackupApproverEmail, EscalationHours. The intake flow calls it once per stage with *Run a Child Flow*.

```
Initialize outcome / decided by / comments    Outcome starts as Cancelled
Get the request
Check the request is still open               Pending Approval or Escalated, otherwise return Cancelled
  Record current stage and approver           CurrentStage, CurrentApproverEmail
  Ask primary approver                        Approve/Reject, first to respond
                                              timeout in the action's settings: PT{EscalationHours}H
  Escalate to backup                          runs only if Ask primary approver timed out
    Mark request as Escalated                 CurrentApproverEmail = backup
    Ask backup approver                       details say the primary didn't respond in time
  Collect the decision                        whichever approval finished
  Get the request after the decision
  Check the request was not cancelled while waiting
    Set outcome / decided by / comments
    Append to approval history                one line per stage: stage | approver | outcome | comments | time
Respond to the parent flow                    outcome, decided by, comments
```

In the intake flow, after the confirmation email:

```
Run each approval stage                       Apply to each over the chain, concurrency 1
  Check no earlier stage ended the request
    Run approval stage                        child flow; backup defaults to the primary,
                                              hours default to ria_DefaultEscalationHours
    Record the stage outcome
    Keep the stage decision
    Check the stage returned a decision       anything but Approve, Reject or Cancelled fails into Catch
Set the final status                          Switch on the outcome
  Approve: Mark request as Approved, Send approved email to requester
  Reject:  Mark request as Rejected, Send rejected email to requester
  Cancelled: nothing, the app already set the status
```

Notes:
- Escalation leaves the primary's approval open. If the primary answers it late, the answer is ignored, because the flow has already moved on to the backup. The Approvals connector has no action to withdraw an approval that has been sent.
- Cancelling is checked at stage boundaries. If a requester cancels while an approval is waiting, the approver's answer is ignored when it comes in and the request stays Cancelled, but the approval itself stays open until someone answers it.
- I tested escalation with the timeout set to `PT5M`, then set it back to `PT{EscalationHours}H`.
- Approvals live in the environment the flow runs in. Approvers in a non-default environment won't see them in the Power Automate Approvals page unless they switch to that environment, so they answer from the approval email instead.

## Error handling

- **Try/Catch scopes in the intake flow.** The Catch scope uses *Configure run after* set to *has failed* and *has timed out*. A failure never leaves a request stuck in `Submitted` with nobody told. The child flow has no Catch of its own. If it fails, *Run approval stage* fails in the intake flow and the intake Catch handles it.
- **Retries.** SharePoint and Outlook actions use the default exponential retry policy, which covers throttling (429) without custom logic.
- **Timeout ceiling.** A flow run can last at most 30 days. The backup approval has no timeout of its own, so a request that both people ignore runs until that limit. I haven't tested that case here.

## Naming

- Flows: `<Area> - <What it does>`, for example `Intake - New Request`.
- Actions: renamed to say what they do, for example `Get routing rows for request type`, so the run history reads as plain steps.
- Environment variables show up in a flow definition as parameters named `<Display name> (<schema name>)`. A Decimal number variable has to be declared as type `Float`. Declaring it as `Number` makes the save fail with a misleading "missing required field 'definition'" error.
