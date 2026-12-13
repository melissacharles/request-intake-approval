# 0001. SharePoint lists instead of Dataverse

**Status:** Accepted

## Context

The platform needs a place to store requests and routing rules. The two realistic options in Microsoft 365 are SharePoint lists and Dataverse.

- Every Microsoft 365 user already has SharePoint. Dataverse needs Power Apps premium licensing for every user of the app.
- Expected volume is low: tens to a few hundred requests a month per department.
- Requests are internal and low sensitivity (equipment, access, facilities).
- Business owners need to edit routing themselves, and most of them already know how to edit a SharePoint list.

## Decision

Use SharePoint lists, and design around their limits from the start:

- Index every column the app or flows filter on, before data is loaded, to stay clear of the 5,000-item list view threshold.
- Store people as email text columns so app filters are delegable (see [data-model.md](../data-model.md)).
- Keep routing in its own list so it can be secured separately from request data.

## Consequences

- No premium licenses needed. The app runs on the seeded Microsoft 365 Power Apps rights.
- No row-level security. Requesters need edit rights on the Requests list so the app can cancel requests, so anyone using the app could also see or change other people's requests by opening the list directly. Acceptable for this data, not for HR, medical or financial requests.
- No real relationships or transactions. The flows keep the two lists consistent.

## When to revisit

Move to Dataverse if any of these become true:
- Requests carry sensitive or regulated data and need row-level security.
- Volume grows past roughly 100,000 items, or reporting needs relational queries.
- The organization already licenses Dataverse for these users.

The flows only touch data through a small set of actions, so the swap is mostly replacing SharePoint actions with Dataverse ones.
