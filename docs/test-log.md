# Test log

Dev environment (Request Intake Dev), December 13, 2026. All data is sample data. The child flow ran with a 5 minute timeout for test 2, then I set it back to `PT{EscalationHours}H`.

Test users: Avery Lin (stage 1), Casey Morgan (stage 1 backup), Jordan Patel (stage 2), Sam Rivera (stage 2 backup). Approvers answered from the approval email.

| # | Path | Request | Steps | Result |
|---|---|---|---|---|
| 1 | Smoke test | #1 Software Access | Submitted the form | Pass. Item created as Pending Approval with TotalStages 2 and a FlowRunUrl link. "Request #1 received" email arrived. |
| 2 | Escalation | #2 Software Access | Avery did not respond. Casey approved stage 1 after escalation, Jordan approved stage 2 | Pass. Status went Escalated, then Approved. Two lines in ApprovalHistory, DecisionOn set, "approved" email arrived. |
| 3 | Approve, department-specific route | #3 Equipment, Finance | Avery approved stage 1, Jordan approved stage 2 | Pass. Approved after 2 stages. Stage 2 came from the Equipment / Finance row. "Request #3 approved" email arrived. |
| 4 | Reject | #4 Training, HR | Avery rejected with a comment | Pass. Status Rejected, comment in ApprovalHistory, "Request #4 rejected" email arrived. |
| 5 | Cancel | #5 Facilities, Operations | Cancelled from My Requests while waiting on Avery, then Avery approved anyway | Pass. Item stayed Cancelled with no history line, no outcome email. Intake run ended Succeeded. |
| 6 | Cancel from the app | #1 | Cancelled from My Requests | Pass. Status Cancelled. Cancel button is hidden on closed requests. |
| 7 | No routing row | #6 Other | Set the Other / Any / Stage 1 row to Active = No, submitted, then set it back to Yes | Pass. Item set to Error, intake run Failed, alert posted in Request Admins > Alerts with the request ID, failed action and a link to the run. |
| 8 | No routing row, after the alert fix | #7 Other | Same as test 7 after I changed Catch to report the recorded failure reason | Pass. Item set to Error, alert reads "Reason: No active routing row for this request type and department". Routing row set back to Active = Yes. |

## What I noticed

- When a stage is escalated, the primary approver's approval stays open. If they answer late it has no effect.
- A cancelled request's approval also stays open. The flow ignores the answer because it checks the status at each stage boundary.
- In test 7 the alert only showed a generic error ("An action failed. No dependent actions succeeded."), because Catch can't see actions nested in a condition. I changed the flow to record the reason in a variable before failing on purpose, and test 8 confirmed the alert now shows it.
- I didn't test the escalation timeout at its real length (24 to 72 hours) or the 30 day approval ceiling.
