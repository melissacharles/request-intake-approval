# Admin runbook

For whoever supports the platform after handoff.

## Daily

- Check the admin channel for failure alerts. Each alert has the request ID and a link to the failed run.

## Common tasks

### Change an approver

Edit the row in **Approval Routing**. New requests pick it up immediately. Requests already waiting stay with the old approver. Reassign those from the approval in Teams or the Approvals app.

### Add a request type

1. Add the choice value to `RequestType` in both lists.
2. Add the option to the Form.
3. Add routing rows for every stage.
4. Submit a test request.

No flow change is needed.

### Turn off a stage temporarily

Set `Active` to No on that routing row. Turn it back on when done.

## Troubleshooting

| Symptom | Likely cause | Fix |
|---|---|---|
| Request stuck in **Submitted** | Intake flow failed before routing | Open `FlowRunUrl` on the item, read the failed action, fix and resubmit |
| Request in **Error**, alert says no route | No active routing row for that type and department | Add a row (or an `Any` row), then resubmit |
| Request in **Escalated** for days | Backup approver also hasn't responded | Contact the backup, or reassign the approval in Teams |
| Approver says they got no Teams card | Teams notifications off, or wrong email in routing | Check the approver email, ask them to check the Approvals app |
| Requester can't see their request in the app | Email on the item doesn't match their sign-in | Fix `RequesterEmail` on the item |
| Flow turned itself off | Connection expired or its owner left | Fix the connection reference under the solution and turn the flow back on |

### Resubmitting a failed request

1. Fix the cause.
2. Open the failed intake run and choose **Resubmit**.
3. Confirm the item moved to **Pending Approval**.

## Ownership

- Flows and connections are owned by the service account. Personal accounts shouldn't own anything in prod.
- Routing list: business owner.
- Changes to the app or flows go through Dev and a managed release, never as edits in Prod.
