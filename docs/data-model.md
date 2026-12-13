# Data model

Two SharePoint lists. `scripts/Provision-SharePoint.ps1` creates both, with the columns and indexes below.

## Requests

One item per request.

| Column | Type | Notes |
|---|---|---|
| Title | Single line | Short summary from the form |
| RequestType | Choice | Software Access, Equipment, Facilities, Training, Other |
| Department | Choice | Finance, HR, IT, Operations, Member Services |
| Description | Multiple lines | Plain text |
| Priority | Choice | Low, Normal, High |
| RequesterEmail | Single line | **Indexed.** Used by the app to filter "my requests" |
| RequesterName | Single line | |
| Status | Choice | Submitted, Pending Approval, Escalated, Approved, Rejected, Cancelled, Completed, Error. **Indexed**. Completed is set by hand when an approved request is fulfilled. The flows never set it |
| CurrentStage | Number | 1-based stage currently waiting |
| TotalStages | Number | Set at intake from the routing list |
| CurrentApproverEmail | Single line | Who the open approval is assigned to |
| SubmittedOn | Date and time | **Indexed** |
| DecisionOn | Date and time | Final decision |
| DecisionComments | Multiple lines | Comments from the deciding approver |
| ApprovalHistory | Multiple lines | One line appended per stage: stage, approver, outcome, time |
| FormResponseId | Single line | Forms response ID, so a request can be traced back to its submission |
| FlowRunUrl | Hyperlink | Link to the intake flow run, for troubleshooting |

### Why the email columns are text, not Person

Power Apps can't delegate a filter on a Person column to SharePoint. Filtering a list of more than 2,000 items on a Person column silently returns only the first page. A filter on an indexed text column is delegated, so `Filter(Requests, RequesterEmail = User().Email)` stays correct at any size.

### Indexes

SharePoint blocks queries on lists over 5,000 items unless the filtered column is indexed. `RequesterEmail`, `Status` and `SubmittedOn` are the columns the app and flows filter or sort on, so all three are indexed when the list is created, before any data goes in.

## Approval Routing

One item per approval stage, per request type and department. This is the list a business owner maintains.

| Column | Type | Notes |
|---|---|---|
| Title | Single line | Readable label, for example `Software Access / IT / Stage 1` |
| RequestType | Choice | Same choices as Requests |
| Department | Choice | Same choices as Requests, plus `Any` |
| Stage | Number | 1, 2, 3... |
| ApproverEmail | Single line | Primary approver |
| BackupApproverEmail | Single line | Gets the approval if the primary doesn't respond in time |
| EscalationHours | Number | Hours to wait before escalating. Blank uses the environment default |
| Active | Yes/No | Turn a stage off without deleting it |

Routing lookup: the intake flow takes active rows matching the request type and either the request's department or `Any`, then orders them by `Stage`. A department-specific row wins over an `Any` row for the same stage.

If no rows match, the request goes to `Error` and the admin channel is told, rather than the request being auto-approved.
