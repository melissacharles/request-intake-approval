# 0004. Microsoft Forms for intake, Power Apps for status

**Status:** Accepted

## Context

Requests could be submitted through a Power Apps form or a Microsoft Forms form.

## Decision

Use Microsoft Forms for submission and keep the canvas app for checking status and cancelling.

- Forms works on any device with no app to install, and most staff already know it.
- Forms gives branching questions and required fields without any build effort.
- The app stays small: one gallery, one detail screen, one cancel action. That makes it easier to hand off and support.

## Consequences

- Form questions and SharePoint columns have to stay in step by hand. Changing a question means updating the intake flow's mapping.
- Forms can't show live data (for example, a request's current status) while someone is filling it in. That lives in the app.
- If intake later needs lookups against live data, such as picking an asset from inventory, intake moves into the app and Forms is retired.
