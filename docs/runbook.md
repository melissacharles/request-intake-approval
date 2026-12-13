# Admin runbook

For whoever supports the platform after handoff.

## Daily

- Check the admin channel for failure alerts. Each alert has the request ID and a link to the failed run.

## Common tasks

### Change an approver

Edit the row in **Approval Routing**. New requests pick it up immediately. Requests already waiting stay with the old approver. Reassign those from the approval email or from the Approvals page in this platform's environment.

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
| Request stuck in **Submitted** | Intake flow failed and the Catch couldn't mark it as Error | Open `FlowRunUrl` on the item, read the failed action, fix and resubmit |
| Request in **Error**, alert says "No active routing row for this request type and department" | No active routing row for that type and department | Add a row (or an `Any` row), then resubmit |
| Request in **Escalated** for days | Backup approver also hasn't responded | Contact the backup, or reassign the approval from the approval email |
| Approver says they got no approval | Wrong email in routing, or they're looking in the wrong place | Check the approver email in routing. Ask them to check their email, or to switch the Power Automate Approvals page to this platform's environment |
| Requester can't see their request in the app | Email on the item doesn't match their sign-in | Fix `RequesterEmail` on the item |
| Flow turned itself off | Connection expired or its owner left | Fix the connection reference under the solution and turn the flow back on |

### Resubmitting a failed request

1. Fix the cause.
2. Open the failed intake run and choose **Resubmit**.
3. The run starts again from the form response, so it creates a **new** request item with a new number. Check the new item reached **Pending Approval**.
4. Set the old item to **Cancelled** and tell the requester their new request number, since their confirmation email had the old one.

## Ownership

- In prod, flows and connections should be owned by a service account. Personal accounts shouldn't own anything there. In Dev they're owned by my own account.
- Routing list: business owner.
- Changes to the app or flows go through Dev and a managed release, never as edits in Prod.
